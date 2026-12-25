// test/data/content/http_spot_discovery_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/http_photographer_repository.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/discovery/http_explore_catalog_repository.dart';
import 'package:photobooking/data/spots/http_spot_repository.dart';

import '../http/mock_api.dart';

Map<String, Object?> wireEntry(String id, {bool pinned = false}) => {
  'spotId': id,
  'name': 'Điểm $id',
  'city': 'TP.HCM',
  'areaCode': 'hcm',
  'cardUrl': null,
  'lat': 10.77,
  'lng': 106.7,
  'seasonMonths': [12],
  'inSeason': true,
  'providersWeek': 2,
  'pinned': pinned,
};

Map<String, Object?> wireSpot(String id) => {
  'id': id,
  'name': 'Nhà thờ Đức Bà',
  'city': 'TP.HCM',
  'areaCode': 'hcm',
  'point': {'lat': 10.7798, 'lng': 106.699},
  'geohash': 'w3gv',
  'radiusM': 300,
  'cover': {
    'url': 'https://cdn.test/c.jpg',
    'cardUrl': 'https://cdn.test/c.card.jpg',
    'path': '',
  },
  'description': 'Mặt tiền đỏ',
  'tips': ['Sáng sớm'],
  'seasonMonths': [12, 1],
  'pinned': true,
  'hidden': false,
  'status': 'active',
  'hotScore': 5,
  'stats': {
    'posts14d': 3,
    'events': 0,
    'bookings14d': 0,
    'openSchedules': 0,
    'providersWeek': 1,
    'providersWeekend': 0,
  },
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
  'rankedAt': null,
  'updatedBy': 'admin1',
  'managedBy': null,
  'access': {
    'type': 'ticket',
    'fees': [
      {'label': 'Người lớn', 'amountVnd': 50000},
    ],
    'note': '',
    'updatedAt': '2026-11-30T00:00:00.000Z',
    'source': 'staff',
  },
  'openHours': {'start': '06:00', 'end': '18:00'},
};

Map<String, Object?> wirePost(String id, String createdAt) => {
  'id': id,
  'kind': 'work',
  'authorId': 'p1',
  'photographerId': 'p1',
  'serviceId': 's1',
  'images': [
    {'url': 'https://cdn.test/$id.jpg', 'width': 1, 'height': 1},
  ],
  'caption': '',
  'hashtags': <String>[],
  'inPortfolio': true,
  'likeCount': 0,
  'saveCount': 0,
  'createdAt': createdAt,
};

Map<String, Object?> wireSummary(String id) => {
  'id': id,
  'displayName': 'Thợ $id',
  'avatarUrl': null,
  'coverUrl': null,
  'verified': true,
  'businessVerified': false,
  'acceptingOrders': true,
  'specialtyIds': ['portrait'],
  'styleIds': <String>[],
  'areaLabel': 'TP.HCM',
  'lat': 10.77,
  'lng': 106.7,
  'reviewCount': 3,
  'tomatoCount': 3,
  'brickCount': 0,
  'tomatoPct': 100,
  'score': 0.5,
  'completedCount': 4,
  'responseMinutes': 12,
  'startingPriceVnd': 1500000,
  'hasDayPricing': false,
  'nextFreeDate': '2026-12-03',
  'createdAt': '2026-01-01T00:00:00.000Z',
  'providerType': 'artist',
  'approvedAwardCount': 3,
  'studioDistrict': null,
  'hiddenFromDiscovery': false,
  'deletionPending': false,
  'studioId': null,
  'memberCount': 0,
  'assignableMembers': null,
};

void main() {
  test('spot.dart no longer imports cloud_firestore', () {
    final src = File('lib/data/spots/spot.dart').readAsStringSync();
    expect(src.contains('cloud_firestore'), isFalse);
  });

  group('HttpSpotRepository', () {
    test(
      'hot asks for the region key; an empty region falls back to all',
      () async {
        final api = MockApi({
          'GET /v1/spots/hot': (r) {
            final key = r.url.queryParameters['key'];
            return (
              200,
              {
                'key': key,
                'rankedAt': '2026-12-02T00:00:00.000Z',
                'entries': key == 'hue'
                    ? <Object>[]
                    : [wireEntry('pin', pinned: true), wireEntry('a')],
              },
            );
          },
        });
        final repo = HttpSpotRepository(api.api());
        final hcm = await repo.hot('hcm');
        expect(api.requests.single.url.queryParameters, {'key': 'hcm'});
        expect(hcm.map((e) => e.spotId), ['pin', 'a']);
        expect(hcm.first.pinned, isTrue);
        expect(hcm.first.providersWeek, 2);
        final hue = await repo.hot('hue');
        expect(api.requests.map((r) => r.url.queryParameters['key']).skip(1), [
          'hue',
          'all',
        ]);
        expect(hue, hasLength(2));
      },
    );

    test(
      'directory, spot (404 is null) and the S30 fields map from the wire',
      () async {
        final api = MockApi({
          'GET /v1/spots/directory': (r) => (
            200,
            {
              'items': [
                {
                  ...wireEntry('a'),
                  'radiusM': 500,
                  'hidden': true,
                  'hotScore': 7,
                  'openSchedules': 1,
                  'providersWeekend': 0,
                  'upcomingEvents': 2,
                },
              ],
            },
          ),
          'GET /v1/spots/s1': (r) => (200, wireSpot('s1')),
        });
        final repo = HttpSpotRepository(api.api());
        final dir = await repo.directory();
        expect(dir.single.hidden, isTrue);
        expect(dir.single.radiusM, 500);
        expect(dir.single.upcomingEvents, 2);
        final s = (await repo.spot('s1'))!;
        expect(s.lat, 10.7798);
        expect(s.cover?.cardUrl, 'https://cdn.test/c.card.jpg');
        expect(s.pinned, isTrue);
        expect(s.archived, isFalse);
        expect(s.stats.posts14d, 3);
        expect(s.isTicketed, isTrue);
        expect(s.access?.fees.single.amountVnd, 50000);
        expect(s.openHours?.start, '06:00');
        expect(await repo.spot('ghost'), isNull);
      },
    );

    test('postsAt pages with the server cursor of the previous page', () async {
      final api = MockApi({
        'GET /v1/spots/s1/posts': (r) => r.url.queryParameters['after'] == 'CUR'
            ? (
                200,
                {
                  'items': [wirePost('p3', '2026-11-01T00:00:00.000Z')],
                  'next': null,
                },
              )
            : (
                200,
                {
                  'items': [
                    wirePost('p1', '2026-11-03T00:00:00.000Z'),
                    wirePost('p2', '2026-11-02T00:00:00.000Z'),
                  ],
                  'next': 'CUR',
                },
              ),
      });
      final repo = HttpSpotRepository(api.api());
      final first = await repo.postsAt('s1', limit: 2);
      expect(first.map((p) => p.id), ['p1', 'p2']);
      final next = await repo.postsAt(
        's1',
        before: first.last.createdAt,
        limit: 2,
      );
      expect(api.requests.last.url.queryParameters, {
        'after': 'CUR',
        'limit': '2',
      });
      expect(next.map((p) => p.id), ['p3']);
    });

    test('events at a spot are the upcoming events of that spot', () async {
      final api = MockApi({
        'GET /v1/events/upcoming': (_) => (
          200,
          {
            'items': [
              {
                'id': 'e1',
                'title': 'Đi chụp',
                'type': 'photo_walk',
                'status': 'open',
                'host': {'type': 'platform'},
                'startAt': '2026-12-12T01:00:00.000Z',
                'createdAt': '2026-11-30T00:00:00.000Z',
              },
            ],
            'next': null,
          },
        ),
      });
      final repo = HttpSpotRepository(api.api());
      final events = await repo.eventsAt('s1', limit: 5);
      expect(events.map((e) => e.id), ['e1']);
      expect(api.requests.single.url.queryParameters, {
        'spotId': 's1',
        'limit': '5',
      });
    });
  });

  group('HttpExploreCatalogRepository', () {
    test('load maps one stat per specialty', () async {
      final api = MockApi({
        'GET /v1/discovery/explore': (r) => (
          200,
          {
            'items': [
              {
                'specialty': 'portrait',
                'label': 'Chân dung',
                'serviceCount': 4,
                'coverUrl': 'https://cdn.test/p.jpg',
              },
              {
                'specialty': 'couple',
                'label': 'Cặp đôi',
                'serviceCount': 0,
                'coverUrl': null,
              },
            ],
          },
        ),
      });
      final cat = await HttpExploreCatalogRepository(api.api()).load();
      expect(cat['portrait']?.serviceCount, 4);
      expect(cat['portrait']?.coverUrl, 'https://cdn.test/p.jpg');
      expect(cat['couple']?.serviceCount, 0);
    });
  });

  group('HttpPhotographerRepository', () {
    test(
      'summaries split 120 ids into requests of 50 and map every field',
      () async {
        final api = MockApi({
          'GET /v1/discovery/photographers': (r) => (
            200,
            {
              'items': [
                for (final id in r.url.queryParameters['ids']!.split(','))
                  wireSummary(id),
              ],
            },
          ),
        });
        final got = await HttpPhotographerRepository(api.api())
            .summaries([for (var i = 0; i < 120; i++) 'p$i']);
        expect(
          api.requests.map(
            (r) => r.url.queryParameters['ids']!.split(',').length,
          ),
          [50, 50, 20],
        );
        final p = got['p0']!;
        expect(p.providerType, ProviderType.artist);
        expect(p.score, 0.5);
        expect(p.startingPriceVnd, 1500000);
        expect(p.nextFreeDate, '2026-12-03');
        expect(p.createdAt, DateTime.utc(2026));
        expect(p.acceptingOrders, isTrue);
      },
    );

    test('freeThisWeek sends from and to as Vietnam days', () async {
      final api = MockApi({
        'GET /v1/discovery/free-this-week': (r) => (
          200,
          {
            'items': [wireSummary('a')],
          },
        ),
      });
      final repo = HttpPhotographerRepository(api.api());
      // 2026-12-02 20:00 UTC is already 2026-12-03 in Vietnam.
      final got = await repo.freeThisWeek(
        now: DateTime.utc(2026, 12, 2, 20),
        limit: 12,
      );
      expect(api.requests.single.url.queryParameters, {
        'from': '2026-12-03',
        'to': '2026-12-10',
        'limit': '12',
      });
      expect(got.single.id, 'a');
    });

    test('candidates send only the geohash-6 cell and the limit, never coordinates', () async {
      final api = MockApi({
        'GET /v1/discovery/candidates': (r) => (
          200,
          {
            'items': [wireSummary('a'), wireSummary('b')],
          },
        ),
      });
      var cell = 'w3gvk1';
      final repo = HttpPhotographerRepository(api.api(), geohash6: () => cell);
      expect((await repo.candidates(limit: 500)).map((p) => p.id), ['a', 'b']);
      final q = api.requests.last.url.queryParameters;
      expect(q, {'geohash6': 'w3gvk1', 'limit': '200'});
      expect(
        q.keys.any((k) => k.contains('lat') || k.contains('lng')),
        isFalse,
      );
      cell = '';
      await repo.candidates();
      expect(api.requests.last.url.queryParameters, {'limit': '200'});
      expect(await repo.membersOf('studio1'), isEmpty);
    });
  });
}
