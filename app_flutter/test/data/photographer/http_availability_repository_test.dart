// test/data/photographer/http_availability_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/photographer/http_availability_repository.dart';

import '../http/mock_api.dart';

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  HttpAvailabilityRepository make(MockApi mock) =>
      HttpAvailabilityRepository(mock.api(), channel: channel);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('watchRange asks for the range, maps the days and refetches on availability:<uid>', () async {
    var round = 0;
    final mock = MockApi({
      'GET /v1/photographers/p1/availability': (r) {
        expect(r.url.queryParameters['from'], '2026-11-01');
        expect(r.url.queryParameters['to'], '2026-11-30');
        round++;
        return (
          200,
          {
            'items': [
              {'day': '2026-11-12', 'state': 'off'},
              if (round > 1) {'day': '2026-11-13', 'state': 'booked', 'bookingId': 'b1'},
            ],
          },
        );
      },
    });
    final seen = <Map<DateTime, DayState>>[];
    final sub = make(mock)
        .watchRange('p1', from: DateTime.utc(2026, 11), to: DateTime.utc(2026, 11, 30))
        .listen((m) => seen.add({for (final e in m.entries) e.key: e.value.state}));
    await settle();
    expect(seen.single, {DateTime.utc(2026, 11, 12): DayState.off});
    expect(channel.listenersFor('availability:p1'), 1);
    channel.emit(const ChangeEvent(topic: 'availability:p1', kind: 'changed'));
    await settle();
    expect(seen.last.length, 2);
    expect(seen.last[DateTime.utc(2026, 11, 13)], DayState.booked);
    await sub.cancel();
  });

  test('a range longer than the server accepts is read in slices', () async {
    final ranges = <(String, String)>[];
    final mock = MockApi({
      'GET /v1/photographers/p1/availability': (r) {
        ranges.add((r.url.queryParameters['from']!, r.url.queryParameters['to']!));
        return (200, {'items': <Object?>[]});
      },
    });
    final days = await make(mock)
        .watchRange('p1', from: DateTime.utc(2026, 1, 1), to: DateTime.utc(2026, 12, 31))
        .first;
    expect(days, isEmpty);
    expect(ranges.first.$1, '2026-01-01');
    expect(ranges.last.$2, '2026-12-31');
    // every slice is within 124 days and the slices touch without overlap
    for (final (from, to) in ranges) {
      final span = parseDayKey(to)!.difference(parseDayKey(from)!).inDays + 1;
      expect(span, lessThanOrEqualTo(124));
    }
    for (var i = 1; i < ranges.length; i++) {
      expect(
        parseDayKey(ranges[i].$1)!.difference(parseDayKey(ranges[i - 1].$2)!).inDays,
        1,
      );
    }
  });

  test('a day it cannot read fails the read: dropping it would show a blocked day as free', () async {
    final mock = MockApi({
      'GET /v1/photographers/p1/availability': (_) => (
        200,
        {
          'items': [
            {'day': '2026-11-12', 'state': 'off'},
            {'day': 'not-a-day', 'state': 'off'},
          ],
        },
      ),
    });
    await expectLater(
      make(mock).watchRange('p1', from: DateTime.utc(2026, 11), to: DateTime.utc(2026, 11, 30)),
      emitsError(isA<Object>()),
    );
  });

  test('markOff and clearOff put the days in one PUT each', () async {
    final bodies = <Object?>[];
    final mock = MockApi({
      'PUT /v1/photographers/p1/availability': (r) {
        bodies.add(jsonDecode(r.body));
        return (200, {'ok': true});
      },
    });
    final repo = make(mock);
    await repo.markOff('p1', [DateTime.utc(2026, 11, 12), DateTime.utc(2026, 11, 13)]);
    await repo.clearOff('p1', [DateTime.utc(2026, 11, 12)]);
    expect(bodies, [
      {'off': ['2026-11-12', '2026-11-13'], 'clear': <String>[]},
      {'off': <String>[], 'clear': ['2026-11-12']},
    ]);
  });

  test('more than 62 days are sent in several calls', () async {
    final bodies = <Map>[];
    final mock = MockApi({
      'PUT /v1/photographers/p1/availability': (r) {
        bodies.add(jsonDecode(r.body) as Map);
        return (200, {'ok': true});
      },
    });
    final days = [
      for (var i = 0; i < 70; i++) DateTime.utc(2027, 1, 1).add(Duration(days: i)),
    ];
    await make(mock).markOff('p1', days);
    expect(bodies.length, 2);
    expect((bodies[0]['off'] as List).length, 62);
    expect((bodies[1]['off'] as List).length, 8);
  });

  test('nothing to change sends nothing', () async {
    final mock = MockApi();
    await make(mock).markOff('p1', const []);
    await make(mock).clearOff('p1', const []);
    expect(mock.requests, isEmpty);
  });

  test('a refused write is an ApiException with the server code', () async {
    final mock = MockApi({
      'PUT /v1/photographers/p1/availability': (_) => (409, apiError('conflict')),
    });
    await expectLater(
      make(mock).markOff('p1', [DateTime.utc(2026, 11, 12)]),
      throwsA(
        isA<Object>().having((e) => e.toString(), 'text', contains('conflict')),
      ),
    );
  });
}
