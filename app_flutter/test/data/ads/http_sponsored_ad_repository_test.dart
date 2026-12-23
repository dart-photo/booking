import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/ads/http_sponsored_ad_repository.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/data/ads/sponsored_ad_repository.dart';

import '../http/mock_api.dart';

Map<String, Object?> _view() => {
  'id': 'ctr_sad_waiting',
  'slot': 'waiting',
  'sponsorKind': 'vendor',
  'sponsorName': 'Áo dài Hoa Sen',
  'title': 'Thuê áo dài chụp Tết',
  'body': 'Giảm 10%',
  'imageUrl': 'https://media.nag.test/sponsored/a.jpg',
  'ctaLabel': 'Xem ngay',
  'target': {'kind': 'url', 'userId': null, 'url': 'https://aodai.nag.test'},
};

void main() {
  group('HttpSponsoredAdRepository.pick', () {
    test('maps the item, with the slot and geohash5 in the query', () async {
      final mock = MockApi({
        'GET /v1/ads/sponsored': (_) => (200, {'item': _view()}),
      });
      final repo = HttpSponsoredAdRepository(mock.api());
      final ad = await repo.pick(SponsoredSlot.waiting, geohash5: 'w3gv2');
      expect(ad, isNotNull);
      expect(ad!.id, 'ctr_sad_waiting');
      expect(ad.slot, SponsoredSlot.waiting);
      expect(ad.sponsorKind, 'vendor');
      expect(ad.sponsorName, 'Áo dài Hoa Sen');
      expect(ad.title, 'Thuê áo dài chụp Tết');
      expect(ad.body, 'Giảm 10%');
      expect(ad.imageUrl, 'https://media.nag.test/sponsored/a.jpg');
      expect(ad.ctaLabel, 'Xem ngay');
      expect(ad.target.kind, SponsoredTargetKind.url);
      expect(ad.target.url, Uri.parse('https://aodai.nag.test'));
      expect(ad.target.userId, isNull);
      final q = mock.requests.single.url.queryParameters;
      expect(q, {'slot': 'waiting', 'geohash5': 'w3gv2'});
    });

    test('a profile target carries the user id', () async {
      final mock = MockApi({
        'GET /v1/ads/sponsored': (_) => (
          200,
          {
            'item': {
              ..._view(),
              'slot': 'unlock',
              'body': null,
              'target': {
                'kind': 'profile',
                'userId': 'ctr_studio',
                'url': null,
              },
            },
          },
        ),
      });
      final ad = await HttpSponsoredAdRepository(mock.api())
          .pick(SponsoredSlot.unlock);
      expect(ad!.slot, SponsoredSlot.unlock);
      expect(ad.body, isNull);
      expect(ad.target.kind, SponsoredTargetKind.profile);
      expect(ad.target.userId, 'ctr_studio');
      expect(mock.requests.single.url.queryParameters, {'slot': 'unlock'});
    });

    test('null item, an error or a malformed item map to null', () async {
      for (final handler in <MockHandler>[
        (_) => (200, {'item': null}),
        (_) => (500, apiError('internal')),
        (_) => (429, apiError('resource_exhausted')),
        (_) => (
          200,
          {
            'item': {'id': 3},
          },
        ),
        (_) => (
          200,
          {
            'item': {
              ..._view(),
              'target': {'kind': 'url', 'url': 'http://x'},
            },
          },
        ),
      ]) {
        final mock = MockApi({'GET /v1/ads/sponsored': handler});
        expect(
          await HttpSponsoredAdRepository(mock.api())
              .pick(SponsoredSlot.waiting),
          isNull,
        );
      }
    });
  });

  group('HttpSponsoredAdRepository.record', () {
    test('posts the kind to the events path', () async {
      final mock = MockApi({
        'POST /v1/ads/sponsored/ad_1/events': (_) => (204, null),
      });
      await HttpSponsoredAdRepository(mock.api())
          .record('ad_1', SponsoredEvent.completion);
      final r = mock.requests.single;
      expect(r.method, 'POST');
      expect(jsonDecode(r.body), {'kind': 'completion'});
    });

    test('swallows a 500, a 429 and a 404', () async {
      for (final status in [500, 429, 404]) {
        final mock = MockApi({
          'POST /v1/ads/sponsored/ad_1/events': (_) => (status, apiError('x')),
        });
        await expectLater(
          HttpSponsoredAdRepository(mock.api())
              .record('ad_1', SponsoredEvent.click),
          completes,
        );
      }
    });
  });

  test(
    'FakeSponsoredAdRepository returns next and keeps what was recorded',
    () async {
      final fake = FakeSponsoredAdRepository();
      expect(await fake.pick(SponsoredSlot.waiting), isNull);
      final ad = sponsoredAdFromJson(_view())!;
      fake.next = ad;
      expect(await fake.pick(SponsoredSlot.waiting), ad);
      expect(fake.picks, [SponsoredSlot.waiting, SponsoredSlot.waiting]);
      await fake.record('a', SponsoredEvent.impression);
      expect(fake.recorded, [('a', SponsoredEvent.impression)]);
    },
  );
}
