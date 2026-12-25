import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/events/http_nearby_events_repository.dart';

import 'mock_api.dart';

Map<String, Object?> _summary(String id) => {
  'id': id,
  'title': 'Sự kiện $id',
  'type': 'photo_walk',
  'status': 'open',
  'host': {'type': 'platform'},
  'createdBy': 'staff1',
  'startAt': '2026-12-12T01:00:00.000Z',
  'endAt': '2026-12-12T03:00:00.000Z',
  'location': {'name': 'Hồ Gươm', 'geohash': 'w7er8'},
  'price': 0,
  'capacity': 20,
  'registeredCount': 3,
  'heldCount': 1,
  'coverUrl': null,
  'createdAt': '2026-11-30T00:00:00.000Z',
};

void main() {
  HttpNearbyEventsRepository make(MockApi mock) =>
      HttpNearbyEventsRepository(api: mock.api());

  test('inCells sends cells and returns every event of the page set', () async {
    final mock = MockApi({
      'GET /v1/events/nearby': (r) => r.url.queryParameters['after'] == 'C1'
          ? (200, {'items': [_summary('e3')], 'next': null})
          : (200, {'items': [_summary('e1'), _summary('e2')], 'next': 'C1'}),
    });
    final out = await make(mock).inCells(
      ['w7er', 'w7es'],
      from: DateTime.utc(2026, 12, 1, 5),
      limit: 2,
    );
    expect(out.map((e) => e.id), ['e1', 'e2', 'e3']);
    final q = mock.requests.first.url.queryParameters;
    expect(q['cells'], 'w7er,w7es');
    expect(q['from'], '2026-12-01T05:00:00.000Z');
    expect(mock.requests.last.url.queryParameters['after'], 'C1');
  });

  test('inCells splits more than 32 cells and drops duplicates', () async {
    final mock = MockApi({
      'GET /v1/events/nearby': (_) => (
        200,
        {'items': [_summary('e1')], 'next': null},
      ),
    });
    final cells = [for (var i = 0; i < 40; i++) 'w7${'bcdefghjkmnpqrstuvwxyz0123456789'[i % 32]}${i < 32 ? 'b' : 'c'}'];
    final out = await make(mock).inCells(cells, from: DateTime.utc(2026, 12, 1));
    expect(mock.requests, hasLength(2));
    expect(
      mock.requests.first.url.queryParameters['cells']!.split(',').length,
      32,
    );
    expect(out.map((e) => e.id), ['e1']);
  });

  test('upcoming reads listEvents with from and limit', () async {
    final mock = MockApi({
      'GET /v1/events/upcoming': (_) => (
        200,
        {'items': [_summary('e1')], 'next': 'x'},
      ),
    });
    final out = await make(mock).upcoming(
      from: DateTime.utc(2026, 12, 1),
      limit: 7,
    );
    expect(mock.requests.single.url.queryParameters, {
      'from': '2026-12-01T00:00:00.000Z',
      'limit': '7',
    });
    expect(out.map((e) => e.id), ['e1']);
  });

  test('countCreatedSince honours cap', () async {
    final mock = MockApi({
      'GET /v1/events/nearby/count': (_) => (200, {'count': 42}),
    });
    final n = await make(mock).countCreatedSince(
      cells: ['w7er'],
      since: DateTime.utc(2026, 11, 1),
      cap: 10,
    );
    expect(n, 10);
    expect(mock.requests.single.url.queryParameters, {
      'cells': 'w7er',
      'since': '2026-11-01T00:00:00.000Z',
      'cap': '10',
    });
  });

  test('countCreatedSince sends no cells or since when unset', () async {
    final mock = MockApi({
      'GET /v1/events/nearby/count': (_) => (200, {'count': 3}),
    });
    expect(await make(mock).countCreatedSince(), 3);
    expect(mock.requests.single.url.queryParameters, {'cap': '10'});
  });
}
