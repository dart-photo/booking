// test/data/content/saved_spots_test.dart
//
// Saved photo spots (be#63): the HTTP adapter over saveSpot / unsaveSpot /
// listSavedSpots / checkSavedSpots and the `user:<uid>:saved` topic, the Fake
// and the Firestore adapter (spots are saved on the API only).
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/content/fake_content_repositories.dart';
import 'package:photobooking/data/content/firestore_saved_follow_repository.dart';
import 'package:photobooking/data/content/http_saved_follow_repository.dart';
import 'package:photobooking/data/content/saved_follow.dart';
import 'package:photobooking/data/content/saved_follow_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/spots/spot.dart';

import '../http/mock_api.dart';

Map<String, Object?> wireSaved(
  String id, {
  String savedAt = '2026-12-01T08:00:00.000Z',
  bool archived = false,
}) => {
  'spotId': id,
  'name': 'Điểm $id',
  'city': 'TP.HCM',
  'areaCode': 'hcm',
  'cardUrl': 'https://cdn.test/$id.card.jpg',
  'lat': 10.77,
  'lng': 106.7,
  'radiusM': 300,
  'seasonMonths': [12, 1],
  'inSeason': true,
  'providersWeek': 2,
  'pinned': false,
  'hidden': false,
  'hotScore': 4,
  'openSchedules': 1,
  'providersWeekend': 3,
  'upcomingEvents': 0,
  'savedAt': savedAt,
  'archived': archived,
};

SpotEntry entry(String id) => SpotEntry(
  spotId: id,
  name: 'Điểm $id',
  city: 'TP.HCM',
  areaCode: 'hcm',
  cardUrl: null,
  lat: 10.77,
  lng: 106.7,
  radiusM: 300,
  seasonMonths: const [12],
  inSeason: true,
  pinned: false,
  hidden: false,
  hotScore: 0,
  openSchedules: 0,
  providersWeek: 0,
  providersWeekend: 0,
  upcomingEvents: 0,
);

void main() {
  group('HttpSavedFollowRepository saved spots (be#63)', () {
    HttpSavedFollowRepository repo(MockApi mock, {RealtimeChannel? channel}) =>
        HttpSavedFollowRepository(
          mock.api(),
          photographers: FakePhotographerRepository(),
          channel: channel,
        );

    test('setSpotSaved(true) is PUT …/save, false is DELETE', () async {
      final mock = MockApi({
        'PUT /v1/spots/s1/save': (_) => (204, null),
        'DELETE /v1/spots/s1/save': (_) => (204, null),
      });
      final r = repo(mock);
      await r.setSpotSaved('u1', 's1', true);
      await r.setSpotSaved('u1', 's1', false);
      expect(mock.calls, ['PUT /v1/spots/s1/save', 'DELETE /v1/spots/s1/save']);
    });

    test('savedSpots maps the page, savedAt, archived and next', () async {
      final mock = MockApi({
        'GET /v1/me/saved-spots': (_) => (
          200,
          {
            'items': [
              wireSaved('s2', savedAt: '2026-12-02T08:00:00.000Z'),
              wireSaved('s1', archived: true),
            ],
            'next': 'cur2',
          },
        ),
      });
      final page = await repo(mock).savedSpots('u1', cursor: 'cur1', limit: 2);
      expect([for (final s in page.items) s.spotId], ['s2', 's1']);
      expect(page.cursor, 'cur2');
      final first = page.items.first;
      expect(first.spot.name, 'Điểm s2');
      expect(first.spot.providersWeekend, 3);
      expect(first.savedAt, DateTime.utc(2026, 12, 2, 8));
      expect(first.savedAt.isUtc, isTrue);
      expect(first.archived, isFalse);
      expect(page.items.last.archived, isTrue);
      final q = mock.requests.single.url.queryParameters;
      expect(q, {'after': 'cur1', 'limit': '2'});
    });

    test(
      'the last page has no cursor; a row without spotId is skipped',
      () async {
        final mock = MockApi({
          'GET /v1/me/saved-spots': (_) => (
            200,
            {
              'items': [
                wireSaved('s1'),
                {'name': 'no id', 'savedAt': '2026-12-01T08:00:00.000Z'},
              ],
              'next': null,
            },
          ),
        });
        final page = await repo(mock).savedSpots('u1');
        expect([for (final s in page.items) s.spotId], ['s1']);
        expect(page.cursor, isNull);
        expect(
          mock.requests.single.url.queryParameters.containsKey('after'),
          isFalse,
        );
      },
    );

    test('isSpotSaved asks checkSavedSpots for that one spot', () async {
      final mock = MockApi({
        'GET /v1/me/saved-spots/check': (r) => (
          200,
          {
            'saved': [if (r.url.queryParameters['spotIds'] == 's1') 's1'],
          },
        ),
      });
      final r = repo(mock);
      expect(await r.isSpotSaved('u1', 's1'), isTrue);
      expect(await r.isSpotSaved('u1', 's2'), isFalse);
      expect(
        [for (final q in mock.requests) q.url.queryParameters['spotIds']],
        ['s1', 's2'],
      );
      // An id the API cannot name is never asked.
      expect(await r.isSpotSaved('u1', 'a/b'), isFalse);
      expect(mock.requests, hasLength(2));
    });

    test(
      'a change on user:<uid>:saved refetches the first page once',
      () async {
        var items = [wireSaved('s1')];
        final mock = MockApi({
          'GET /v1/me/saved-spots': (_) =>
              (200, {'items': items, 'next': null}),
        });
        final channel = FakeRealtimeChannel();
        final seen = <List<String>>[];
        final sub = repo(mock, channel: channel)
            .watchSavedSpots('u1')
            .listen((p) => seen.add([for (final s in p.items) s.spotId]));
        await pumpEventQueue();
        expect(channel.listenersFor('user:u1:saved'), 1);
        items = [wireSaved('s2'), ...items];
        channel.emit(
          const ChangeEvent(topic: 'user:u1:saved', kind: 'changed'),
        );
        // watchQuery refetches after 300 ms of quiet.
        await Future<void>.delayed(const Duration(milliseconds: 400));
        await pumpEventQueue();
        await sub.cancel();
        expect(seen, [
          ['s1'],
          ['s2', 's1'],
        ]);
        expect(mock.calls, [
          'GET /v1/me/saved-spots',
          'GET /v1/me/saved-spots',
        ]);
        expect(channel.hasAnyListeners, isFalse);
      },
    );
  });

  group('FakeSavedFollowRepository saved spots', () {
    test(
      'save, list newest first with archived kept, check and unsave',
      () async {
        final repo = FakeSavedFollowRepository()
          ..spotEntries.addAll({
            's1': entry('s1'),
            's2': entry('s2'),
            's3': entry('s3'),
          })
          ..archivedSpotIds.add('s3');
        repo.addSavedSpot('u1', 's1', DateTime.utc(2026, 12, 1));
        repo.addSavedSpot('u1', 's3', DateTime.utc(2026, 12, 2));
        await repo.setSpotSaved('u1', 's2', true);
        await repo.setSpotSaved('u1', 's2', true); // idempotent

        final page = await repo.savedSpots('u1');
        expect([for (final s in page.items) s.spotId], ['s2', 's3', 's1']);
        expect([for (final s in page.items) s.archived], [false, true, false]);
        expect(await repo.isSpotSaved('u1', 's2'), isTrue);
        expect(await repo.isSpotSaved('u2', 's2'), isFalse);

        await repo.setSpotSaved('u1', 's2', false);
        expect(await repo.isSpotSaved('u1', 's2'), isFalse);
        expect((await repo.savedSpots('u1')).items, hasLength(2));
      },
    );

    test('pages by cursor', () async {
      final repo = FakeSavedFollowRepository()
        ..spotEntries.addAll({
          for (final id in ['a', 'b', 'c']) id: entry(id),
        });
      for (final (i, id) in ['a', 'b', 'c'].indexed) {
        repo.addSavedSpot('u1', id, DateTime.utc(2026, 12, 1 + i));
      }
      final first = await repo.savedSpots('u1', limit: 2);
      expect([for (final s in first.items) s.spotId], ['c', 'b']);
      expect(first.cursor, isNotNull);
      final rest = await repo.savedSpots('u1', cursor: first.cursor, limit: 2);
      expect([for (final s in rest.items) s.spotId], ['a']);
      expect(rest.cursor, isNull);
    });

    test('watchSavedSpots emits again after a save', () async {
      final repo = FakeSavedFollowRepository()..spotEntries['s1'] = entry('s1');
      final seen = <int>[];
      final sub = repo
          .watchSavedSpots('u1')
          .listen((p) => seen.add(p.items.length));
      await pumpEventQueue();
      await repo.setSpotSaved('u1', 's1', true);
      await pumpEventQueue();
      await sub.cancel();
      expect(seen, [0, 1]);
    });
  });

  group('FirestoreSavedFollowRepository saved spots', () {
    final repo = FirestoreSavedFollowRepository(
      db: FakeFirebaseFirestore(),
      posts: FakePostRepository(),
      photographers: FakePhotographerRepository(),
    );
    Matcher apiOnly = throwsA(
      isA<UnsupportedError>().having(
        (e) => e.message,
        'message',
        'spots are saved on the API only',
      ),
    );

    test('every saved-spot call is unsupported', () {
      expect(() => repo.savedSpots('u1'), apiOnly);
      expect(() => repo.isSpotSaved('u1', 's1'), apiOnly);
      expect(() => repo.setSpotSaved('u1', 's1', true), apiOnly);
      expect(repo.watchSavedSpots('u1'), emitsError(isA<UnsupportedError>()));
    });
  });

  group('providers', () {
    ProviderContainer container(FakeSavedFollowRepository repo, {String? uid}) {
      final c = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(
              initialUser: uid == null ? null : AuthUser(uid: uid),
            ),
          ),
          savedFollowRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(c.dispose);
      return c;
    }

    test(
      'savedSpotsProvider lists the signed-in user\'s saved spots',
      () async {
        final repo = FakeSavedFollowRepository()
          ..spotEntries['s1'] = entry('s1');
        repo.addSavedSpot('u1', 's1', DateTime.utc(2026, 12, 1));
        final c = container(repo, uid: 'u1');
        final sub = c.listen(savedSpotsProvider, (_, _) {});
        addTearDown(sub.close);
        final page = await c.read(savedSpotsProvider.future);
        expect([for (final s in page.items) s.spotId], ['s1']);
        expect(await c.read(isSpotSavedProvider('s1').future), isTrue);
        expect(await c.read(isSpotSavedProvider('s2').future), isFalse);
      },
    );

    test('signed out: nothing saved and nothing read', () async {
      final repo = FakeSavedFollowRepository();
      final c = container(repo);
      final sub = c.listen(savedSpotsProvider, (_, _) {});
      addTearDown(sub.close);
      expect((await c.read(savedSpotsProvider.future)).items, isEmpty);
      expect(await c.read(isSpotSavedProvider('s1').future), isFalse);
      expect(repo.readCalls, 0);
    });
  });

  test('SavedSpot exposes the spot id', () {
    final s = SavedSpot(
      spot: entry('s1'),
      savedAt: DateTime.utc(2026),
      archived: true,
    );
    expect((s.spotId, s.archived), ('s1', true));
  });
}
