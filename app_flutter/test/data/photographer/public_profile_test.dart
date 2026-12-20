import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/http_photographer_repository.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/photographer/http_public_profile_repository.dart';
import 'package:photobooking/data/photographer/photographer_intro.dart';
import 'package:photobooking/data/photographer/public_profile.dart';

import '../../support/content_fixtures.dart';
import '../http/mock_api.dart';

void main() {
  Map<String, Object?> profileJson() => {
    'id': 'p1',
    'displayName': 'Minh Trí',
    'avatarUrl': 'https://img.test/a.jpg',
    'verified': true,
    'businessVerified': false,
    'acceptingOrders': true,
    'onboardingComplete': true,
    'followerCount': 3,
    'providerType': 'artist',
    'serviceCity': 'Quận 3',
    'startingPrice': 1500000,
    'responseMinutesMedian': 60,
    'bio': 'Ánh sáng tự nhiên.',
    'equipment': ['Sony A7 IV'],
    'reviewCount': 58,
    'completedCount': 112,
    'tomatoCount': 56,
    'brickCount': 2,
    'tomatoPct': 97,
    'score': 0.93,
  };

  group('HttpPublicProfileRepository', () {
    test('maps the profile to a summary and an intro, never a phone', () async {
      final mock = MockApi({
        'GET /v1/photographers/p1': (_) => (200, profileJson()),
        'GET /v1/discovery/photographers': (_) => (200, {'items': <Object>[]}),
      });
      final repo = HttpPublicProfileRepository(
        mock.api(),
        photographers: HttpPhotographerRepository(mock.api()),
      );
      final p = (await repo.load('p1'))!;
      expect(p.id, 'p1');
      expect(
        (p.summary.displayName, p.summary.verified, p.summary.areaLabel),
        ('Minh Trí', true, 'Quận 3'),
      );
      expect((p.summary.reviewCount, p.summary.completedCount), (58, 112));
      expect(p.summary.startingPriceVnd, 1500000);
      expect(p.summary.responseMinutes, 60);
      expect(
        p.intro,
        const PhotographerIntro(
          bio: 'Ánh sáng tự nhiên.',
          equipment: ['Sony A7 IV'],
          onboardingComplete: true,
          acceptingOrders: true,
          verified: true,
          providerType: ProviderType.artist,
        ),
      );
      expect(p.published, isTrue);
    });

    test('the discovery card wins for the card part when it has one', () async {
      final mock = MockApi({
        'GET /v1/photographers/p1': (_) => (200, profileJson()),
        'GET /v1/discovery/photographers': (_) => (
          200,
          {
            'items': [
              {
                'id': 'p1',
                'displayName': 'Minh Trí',
                'coverUrl': 'https://img.test/c.jpg',
                'areaLabel': 'Quận 3, TP.HCM',
                'specialtyIds': ['portrait'],
              },
            ],
          },
        ),
      });
      final repo = HttpPublicProfileRepository(
        mock.api(),
        photographers: HttpPhotographerRepository(mock.api()),
      );
      final p = (await repo.load('p1'))!;
      expect(p.summary.coverUrl, 'https://img.test/c.jpg');
      expect(p.summary.specialtyIds, ['portrait']);
      expect(p.intro.bio, 'Ánh sáng tự nhiên.');
    });

    test('an unknown photographer is null; other errors surface', () async {
      final mock = MockApi({
        'GET /v1/photographers/boom': (_) => (500, apiError('internal')),
      });
      final repo = HttpPublicProfileRepository(
        mock.api(),
        photographers: HttpPhotographerRepository(mock.api()),
      );
      expect(await repo.load('nobody'), isNull);
      await expectLater(repo.load('boom'), throwsA(isA<ApiException>()));
    });
  });
  test('the fake loads by id, counts loads and fails on request', () async {
    final repo = FakePublicProfileRepository([
      PhotographerProfile(summary: fixturePhotographer('p1')),
    ]);
    expect((await repo.load('p1'))!.published, isFalse);
    expect(await repo.load('nobody'), isNull);
    expect(repo.loads, 2);
    repo.failWith = StateError('offline');
    await expectLater(repo.load('p1'), throwsStateError);
  });
}
