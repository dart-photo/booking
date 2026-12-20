import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/recommendation/availability_lookup.dart';
import 'package:photobooking/data/recommendation/http_availability_lookup.dart';

import '../http/mock_api.dart';

void lookupContract(String name, Future<AvailabilityLookup> Function() create) {
  group('AvailabilityLookup contract: $name', () {
    test(
      'reports only the non-free states, for the asked day and ids',
      () async {
        final lookup = await create();
        final r = await lookup.on('2026-10-12', ['p1', 'p2', 'p3', 'p4']);
        expect(r, {
          'p1': DayAvailability.booked,
          'p2': DayAvailability.pending,
          'p3': DayAvailability.off,
        });
      },
    );

    test(
      'another day is free for everybody; no ids is an empty answer',
      () async {
        final lookup = await create();
        expect(await lookup.on('2026-10-13', ['p1', 'p2']), isEmpty);
        expect(await lookup.on('2026-10-12', const []), isEmpty);
      },
    );
  });
}

void main() {
  lookupContract('fake', () async {
    return FakeAvailabilityLookup()
      ..set('p1', '2026-10-12', DayAvailability.booked)
      ..set('p2', '2026-10-12', DayAvailability.pending)
      ..set('p3', '2026-10-12', DayAvailability.off)
      ..set('p4', '2026-10-14', DayAvailability.booked);
  });

  lookupContract('http', () async {
    final states = <String, Map<String, String>>{
      'p1': {'2026-10-12': 'booked'},
      'p2': {'2026-10-12': 'pending'},
      'p3': {'2026-10-12': 'off'},
      'p4': {'2026-10-14': 'booked'},
    };
    return HttpAvailabilityLookup(
      MockApi({
        for (final id in ['p1', 'p2', 'p3', 'p4'])
          'GET /v1/photographers/$id/availability': (r) {
            final day = r.url.queryParameters['from']!;
            expect(r.url.queryParameters['to'], day);
            return (
              200,
              {
                'items': [
                  for (final e in states[id]!.entries)
                    if (e.key == day) {'day': e.key, 'state': e.value},
                ],
              },
            );
          },
      }).api(),
    );
  });

  test('a full day or a state the app does not know counts as booked', () async {
    final lookup = HttpAvailabilityLookup(
      MockApi({
        'GET /v1/photographers/a/availability': (_) => (
          200,
          {
            'items': [
              {'day': '2026-10-12', 'state': 'full'},
            ],
          },
        ),
        'GET /v1/photographers/b/availability': (_) => (
          200,
          {
            'items': [
              {'day': '2026-10-12', 'state': 'spot'},
            ],
          },
        ),
      }).api(),
    );
    expect(await lookup.on('2026-10-12', ['a', 'b']), {
      'a': DayAvailability.booked,
      'b': DayAvailability.booked,
    });
  });

  test('the fake records what was asked, and can fail', () async {
    final fake = FakeAvailabilityLookup();
    await fake.on('2026-10-12', ['a', 'b']);
    expect(fake.requested, [
      ['a', 'b'],
    ]);
    fake.failWith = StateError('offline');
    expect(() => fake.on('2026-10-12', ['a']), throwsStateError);
  });

  test('duplicate ids are read once', () async {
    final mock = MockApi({
      'GET /v1/photographers/p1/availability': (_) => (
        200,
        {
          'items': [
            {'day': '2026-10-12', 'state': 'off'},
          ],
        },
      ),
    });
    final r = await HttpAvailabilityLookup(mock.api())
        .on('2026-10-12', ['p1', 'p1']);
    expect(r, {'p1': DayAvailability.off});
    expect(mock.calls, hasLength(1));
  });
}
