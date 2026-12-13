// test/data/checkins/http_checkin_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/checkins/http_checkin_repository.dart';

import '../http/mock_api.dart';

Map<String, Object?> _item(String id, {Map<String, Object?>? post}) => {
  'id': id,
  'spotId': 'sp1',
  'spotName': 'Nhà thờ Đức Bà',
  'city': 'TP.HCM',
  'takenAt': '2026-12-01T03:00:00.000Z',
  'inSeason': true,
  'source': post == null ? 'handover' : 'post',
  'month': '2026-12',
  'post': ?post,
};

void main() {
  const box = GeoBounds(west: 105.5, south: 20.75, east: 106.25, north: 21.5);

  test('density sends bbox, zoom, days and inSeason and nothing else', () async {
    final mock = MockApi({
      'GET /v1/checkins/density': (_) => (
        200,
        {
          'precision': 5,
          'items': [
            {'cell': 'w7uz4', 'lat': 11.94, 'lng': 108.44, 'count': 37},
          ],
        },
      ),
    });
    final page = await HttpCheckinRepository(mock.api()).density(
      bounds: box,
      zoom: 8.4567891,
      days: 30,
      inSeason: true,
    );
    final q = mock.requests.single.url.queryParameters;
    expect(q.keys.toSet(), {'bbox', 'zoom', 'days', 'inSeason'});
    expect(q['bbox'], '105.5,20.75,106.25,21.5');
    expect(q['zoom'], matches(RegExp(r'^[0-9]{1,2}(\.[0-9]{1,6})?$')));
    expect(q['zoom'], '8.45');
    expect(q['days'], '30');
    expect(q['inSeason'], 'true');
    expect(page.precision, 5);
    expect(page.cells.single.cell, 'w7uz4');
    expect(page.cells.single.count, 37);
    expect(page.spots, isEmpty);
  });

  test('density defaults to 90 days, not in season; zoom is clamped to 0..22', () async {
    final mock = MockApi({
      'GET /v1/checkins/density': (_) => (
        200,
        {
          'precision': null,
          'items': <Object?>[],
          'spots': [
            {
              'spotId': 'sp1',
              'name': 'Đồi chè Cầu Đất',
              'lat': 11.86,
              'lng': 108.57,
              'count': 12,
              'coverUrl': null,
            },
          ],
        },
      ),
    });
    final page = await HttpCheckinRepository(mock.api()).density(
      bounds: box,
      zoom: 23.7,
    );
    final q = mock.requests.single.url.queryParameters;
    expect((q['days'], q['inSeason']), ('90', 'false'));
    expect(double.parse(q['zoom']!), 22);
    expect(page.precision, isNull);
    expect(page.spots.single.spotId, 'sp1');
    expect(page.spots.single.coverUrl, isNull);
    expect(page.spots.single.count, 12);
  });

  test('density errors come out as CheckinError with the server code', () async {
    final mock = MockApi({
      'GET /v1/checkins/density': (_) => (400, apiError('invalid_argument')),
    });
    await expectLater(
      HttpCheckinRepository(mock.api()).density(bounds: box, zoom: 5),
      throwsA(
        isA<CheckinError>().having((e) => e.code, 'code', 'invalid_argument'),
      ),
    );
  });

  test('myCheckins pages with after and limit and maps items', () async {
    final mock = MockApi({
      'GET /v1/me/checkins': (_) => (
        200,
        {
          'items': [
            _item('c2', post: {'id': 'p1', 'imageUrl': 'https://x.test/p1.jpg'}),
            _item('c1'),
          ],
          'next': 'cur2',
        },
      ),
    });
    final repo = HttpCheckinRepository(mock.api());
    final page = await repo.myCheckins(cursor: 'cur1', limit: 50);
    expect(mock.requests.single.url.queryParameters, {
      'after': 'cur1',
      'limit': '50',
    });
    expect(page.next, 'cur2');
    expect(page.items.map((i) => i.id), ['c2', 'c1']);
    expect(page.items.first.source, CheckinSource.post);
    expect(page.items.first.postId, 'p1');
    expect(page.items.first.imageUrl, 'https://x.test/p1.jpg');
    expect(page.items.last.source, CheckinSource.handover);
    expect(page.items.last.postId, isNull);
    expect(page.items.last.month, '2026-12');
    expect(page.items.last.takenAt, DateTime.utc(2026, 12, 1, 3));
  });

  test('userCheckins of a private timeline is CheckinError(not_found)', () async {
    final mock = MockApi();
    await expectLater(
      HttpCheckinRepository(mock.api()).userCheckins('u2'),
      throwsA(isA<CheckinError>().having((e) => e.code, 'code', 'not_found')),
    );
    expect(mock.calls, ['GET /v1/users/u2/checkins']);
    expect(mock.requests.single.url.queryParameters, {'limit': '20'});
  });

  test('timelinePublic reads and setTimelinePublic puts the settings', () async {
    var stored = false;
    final mock = MockApi({
      'GET /v1/me/checkin-settings': (_) => (200, {'timelinePublic': stored}),
      'PUT /v1/me/checkin-settings': (r) {
        stored = (jsonDecode(r.body) as Map)['timelinePublic'] as bool;
        return (200, {'timelinePublic': stored});
      },
    });
    final repo = HttpCheckinRepository(mock.api());
    expect(await repo.timelinePublic(), isFalse);
    await repo.setTimelinePublic(true);
    expect(jsonDecode(mock.requests.last.body), {'timelinePublic': true});
    expect(await repo.timelinePublic(), isTrue);
  });

  group('bbox and zoom stay inside what the server accepts', () {
    Future<Map<String, String>> query(GeoBounds b, {double zoom = 3}) async {
      final mock = MockApi({
        'GET /v1/checkins/density': (_) =>
            (200, {'precision': 5, 'items': <Object?>[]}),
      });
      await HttpCheckinRepository(mock.api()).density(bounds: b, zoom: zoom);
      return mock.requests.single.url.queryParameters;
    }

    test('latitudes are clamped to -90..90', () async {
      final q = await query(
        const GeoBounds(west: 100, south: -95.5, east: 110, north: 91),
      );
      expect(q['bbox'], '100,-90,110,90');
    });

    test('a region past the antimeridian becomes the whole -180..180', () async {
      expect(
        (await query(
          const GeoBounds(west: 170, south: 0, east: 190, north: 10),
        ))['bbox'],
        '-180,0,180,10',
      );
      expect(
        (await query(
          const GeoBounds(west: -540, south: -80, east: 540, north: 80),
        ))['bbox'],
        '-180,-80,180,80',
      );
      expect(
        (await query(
          const GeoBounds(west: -200, south: 0, east: -150, north: 10),
        ))['bbox'],
        '-180,0,180,10',
      );
    });

    test('a reversed box after clamping becomes the whole range', () async {
      expect(
        (await query(
          const GeoBounds(west: 20, south: 0, east: 10, north: 10),
        ))['bbox'],
        '-180,0,180,10',
      );
    });

    test('the box is snapped outward to 0.01° so no exact position leaves', () async {
      // A street-level view around 10.776543, 106.700123.
      const b = GeoBounds(
        west: 106.697123,
        south: 10.773543,
        east: 106.703123,
        north: 10.779543,
      );
      final q = await query(b, zoom: 16.2);
      expect(q['bbox'], '106.69,10.77,106.71,10.78');
      final parts = q['bbox']!.split(',').map(double.parse).toList();
      expect(parts[0] <= b.west && parts[1] <= b.south, isTrue);
      expect(parts[2] >= b.east && parts[3] >= b.north, isTrue);
      for (final p in q['bbox']!.split(',')) {
        expect(p, matches(RegExp(r'^-?\d+(\.\d{1,2})?$')));
      }
      // Already on the grid: unchanged, even where floats are inexact.
      expect(
        (await query(
          const GeoBounds(west: 0.29, south: -0.29, east: 0.57, north: 1.1),
        ))['bbox'],
        '0.29,-0.29,0.57,1.1',
      );
    });

    test('snapping keeps the clamps', () async {
      expect(
        (await query(
          const GeoBounds(
            west: -179.999,
            south: -89.995,
            east: 179.999,
            north: 89.995,
          ),
        ))['bbox'],
        '-180,-90,180,90',
      );
      expect(
        HttpCheckinRepository.serverBounds(
          const GeoBounds(west: 179.991, south: 0, east: 179.999, north: 1),
        ),
        const GeoBounds(west: 179.99, south: 0, east: 180, north: 1),
      );
    });

    test('zoom is truncated, never rounded up across a precision step', () async {
      expect((await query(_box, zoom: 14.996))['zoom'], '14.99');
      expect((await query(_box, zoom: 9.999))['zoom'], '9.99');
    });
  });
}

const _box = GeoBounds(west: 105.5, south: 20.75, east: 106.25, north: 21.5);
