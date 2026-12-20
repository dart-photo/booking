// test/data/photographer/http_setup_repositories_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/http_service_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/photographer/http_photographer_intro_repository.dart';
import 'package:photobooking/data/photographer/http_service_package_repository.dart';
import 'package:photobooking/data/photographer/service_package.dart';

import '../http/mock_api.dart';

Map<String, Object?> _service(
  String id, {
  String name = 'Chân dung',
  int price = 1500000,
  bool active = true,
  int position = 0,
}) => {
  'id': id,
  'photographerId': 'p1',
  'name': name,
  'durationMinutes': 120,
  'priceVnd': price,
  'currency': 'VND',
  'photoCount': 60,
  'editedCount': 40,
  'deliveryDays': 3,
  'active': active,
  'position': position,
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

void main() {
  group('HttpPhotographerIntroRepository', () {
    Map<String, Object?> profile(String bio) => {
      'id': 'p1',
      'bio': bio,
      'equipment': ['Sony A7 IV'],
      'onboardingComplete': true,
      'verified': true,
      'providerType': 'individual',
    };

    test('get reads the intro of the public profile; unknown is null', () async {
      final repo = HttpPhotographerIntroRepository(
        MockApi({
          'GET /v1/photographers/p1': (_) => (200, profile('Xin chào')),
        }).api(),
      );
      final intro = (await repo.get('p1'))!;
      expect(intro.bio, 'Xin chào');
      expect(intro.equipment, ['Sony A7 IV']);
      expect(intro.acceptingOrders, isTrue);
      expect(await repo.get('nobody'), isNull);
    });

    test('save PUTs bio and equipment only, and watch reads again', () async {
      var bio = 'cũ';
      Object? sent;
      final mock = MockApi({
        'GET /v1/photographers/p1': (_) => (200, profile(bio)),
        'PUT /v1/me/photographer/intro': (r) {
          sent = jsonDecode(r.body);
          bio = 'mới';
          return (204, null);
        },
      });
      final repo = HttpPhotographerIntroRepository(mock.api());
      final seen = <String?>[];
      final sub = repo.watch('p1').listen((i) => seen.add(i?.bio));
      await pumpEventQueue();
      expect(seen, ['cũ']);
      await repo.save('p1', bio: 'mới', equipment: const ['X']);
      await pumpEventQueue();
      expect(sent, {
        'bio': 'mới',
        'equipment': ['X'],
      });
      expect(seen, ['cũ', 'mới']);
      await sub.cancel();
    });

    test('a failing read is an error event and the stream stays open', () async {
      final mock = MockApi({
        'GET /v1/photographers/p1': (_) => (500, apiError('internal')),
      });
      final repo = HttpPhotographerIntroRepository(mock.api());
      final errors = <Object>[];
      final sub = repo.watch('p1').listen((_) {}, onError: errors.add);
      await pumpEventQueue();
      expect(errors.single, isA<ApiException>());
      await sub.cancel();
    });
  });

  group('HttpServicePackageRepository', () {
    test('watchMine lists active and hidden packages in the owner order', () async {
      final mock = MockApi({
        'GET /v1/photographers/p1/services': (r) {
          expect(r.url.queryParameters['includeInactive'], 'true');
          return (
            200,
            [
              _service('b', name: 'Cặp đôi', position: 1, active: false),
              _service('a', position: 0),
              {'id': 'bad', 'name': 'X', 'priceVnd': 0},
            ],
          );
        },
      });
      final list = await HttpServicePackageRepository(mock.api())
          .watchMine('p1')
          .first;
      expect(list.map((p) => (p.id, p.active, p.order)), [
        ('a', true, 0),
        ('b', false, 1),
      ]);
    });

    test('writes use the owner endpoints and refresh the watcher', () async {
      final bodies = <String, Object?>{};
      var listed = 0;
      final mock = MockApi({
        'GET /v1/photographers/p1/services': (_) {
          listed++;
          return (200, [_service('s1')]);
        },
        'POST /v1/me/photographer/services': (r) {
          bodies['add'] = jsonDecode(r.body);
          expect(r.headers['Idempotency-Key'], isNotEmpty);
          return (201, _service('s1'));
        },
        'PATCH /v1/me/photographer/services/s1': (r) {
          bodies['patch'] = jsonDecode(r.body);
          return (200, _service('s1'));
        },
        'PUT /v1/me/photographer/services/order': (r) {
          bodies['order'] = jsonDecode(r.body);
          return (204, null);
        },
      });
      final repo = HttpServicePackageRepository(mock.api());
      final sub = repo.watchMine('p1').listen((_) {});
      await pumpEventQueue();
      expect(listed, 1);
      const input = ServicePackageInput(
        name: 'Chân dung',
        priceVnd: 1500000,
        durationMinutes: 120,
        editedCount: 40,
      );
      final created = await repo.add('p1', input);
      expect(created.id, 's1');
      await repo.update('p1', 's1', input);
      await repo.hide('p1', 's1');
      await repo.setActive('p1', 's1', true);
      await repo.reorder('p1', ['s1']);
      await pumpEventQueue();
      expect(bodies['add'], {
        'name': 'Chân dung',
        'priceVnd': 1500000,
        'durationMinutes': 120,
        'editedCount': 40,
      });
      expect(bodies['patch'], {'active': true}, reason: 'the last patch');
      expect(bodies['order'], {
        'ids': ['s1'],
      });
      expect(listed, greaterThan(1));
      await sub.cancel();
    });

    test('a refused write is the ApiException of the server', () async {
      final repo = HttpServicePackageRepository(
        MockApi({
          'PATCH /v1/me/photographer/services/s1': (_) =>
              (403, apiError('forbidden')),
        }).api(),
      );
      await expectLater(
        repo.hide('p1', 's1'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'forbidden'),
        ),
      );
    });
  });

  group('HttpServiceRepository', () {
    test('activeFor lists active services only, limited', () async {
      final mock = MockApi({
        'GET /v1/photographers/p1/services': (r) {
          expect(r.url.queryParameters.containsKey('includeInactive'), isFalse);
          return (
            200,
            [
              _service('a'),
              _service('b', active: false),
              _service('c', name: 'Gia đình'),
            ],
          );
        },
      });
      final repo = HttpServiceRepository(mock.api());
      expect((await repo.activeFor('p1')).map((s) => s.id), ['a', 'c']);
      expect((await repo.activeFor('p1', limit: 1)).map((s) => s.id), ['a']);
      expect(await repo.activeFor('a/b'), isEmpty);
    });

    test('byId finds a hidden service too; unknown ids are null', () async {
      final mock = MockApi({
        'GET /v1/photographers/p1/services': (r) {
          expect(r.url.queryParameters['includeInactive'], 'true');
          return (200, [_service('b', active: false)]);
        },
      });
      final repo = HttpServiceRepository(mock.api());
      final s = (await repo.byId('p1', 'b'))!;
      expect((s.name, s.priceVnd, s.durationMinutes, s.active), (
        'Chân dung',
        1500000,
        120,
        false,
      ));
      expect((s.photoCount, s.editedCount, s.deliveryDays), (60, 40, 3));
      expect(await repo.byId('p1', 'zzz'), isNull);
      expect(await repo.byId('p/1', 'b'), isNull);
      expect(await repo.byId('nobody', 'b'), isNull);
    });
  });
}
