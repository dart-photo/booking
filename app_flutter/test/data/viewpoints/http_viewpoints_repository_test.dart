// test/data/viewpoints/http_viewpoints_repository_test.dart
import 'dart:async';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/http_viewpoints_repository.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_cache.dart';

import '../http/mock_api.dart';
import 'viewpoint_fixtures.dart';

const _route = 'GET /v1/spots/s1/viewpoints';

void main() {
  late Directory root;
  late ViewpointDiskCache cache;
  late DateTime clock;

  setUp(() {
    root = Directory.systemTemp.createTempSync('vp_repo_');
    cache = ViewpointDiskCache(root);
    clock = DateTime.utc(2026, 12, 19, 3);
  });
  tearDown(() => root.deleteSync(recursive: true));

  HttpViewpointsRepository repo(MockApi mock, {FakeRealtimeChannel? channel}) =>
      HttpViewpointsRepository(
        api: mock.api(),
        cache: cache,
        channel: channel ?? FakeRealtimeChannel(),
        now: () => clock,
      );

  MockApi serving(Map<String, Object?> body) =>
      MockApi({_route: (_) => (200, body)});

  test('first listen reads disk then network, and rewrites the file', () async {
    await cache.write(
      's1',
      spotViewpointsJson(viewpoints: [publicViewpointJson('old')]),
      fetchedAt: DateTime.utc(2026, 12, 1),
    );
    final mock = serving(spotViewpointsJson());
    final events = await repo(mock).watchSpot('s1').take(2).toList();
    expect(events[0]!.fromDisk, isTrue);
    expect(events[0]!.viewpoints.single.id, 'old');
    expect(events[1]!.fromDisk, isFalse);
    expect(events[1]!.viewpoints.map((v) => v.id), ['v1', 'v2']);
    // cache.write is unawaited so fakeAsync tests stay microtask-only; poll
    // until real disk I/O finishes rewriting the cache file.
    var stored = await cache.read('s1');
    for (var i = 0; i < 200; i++) {
      if (stored != null &&
          stored.viewpoints.length == 2 &&
          stored.viewpoints.first.id == 'v1') {
        break;
      }
      await Future<void>.delayed(const Duration(milliseconds: 5));
      stored = await cache.read('s1');
    }
    expect(stored, isNotNull);
    expect(stored!.viewpoints.map((v) => v.id), ['v1', 'v2']);
    expect(stored.fetchedAt, clock);
  });

  test('spotAt posts the point and answers the first spot, or null', () async {
    var items = <Object?>[
      {'spotId': 's1', 'name': 'A', 'walkNeeded': false, 'byBorder': true},
      {'spotId': 's2', 'name': 'B', 'walkNeeded': false, 'byBorder': true},
    ];
    final mock = MockApi({
      'POST /v1/spots/lookup': (_) => (200, {'items': items}),
    });
    const at = MapPoint(lat: 10.78, lng: 106.7);
    expect(await repo(mock).spotAt(at), 's1');
    items = [];
    expect(await repo(mock).spotAt(at), isNull);
  });

  test('the request has no idempotency-key', () async {
    final mock = serving(spotViewpointsJson());
    await repo(mock).watchSpot('s1').first;
    expect(
      mock.requests.single.headers.keys,
      isNot(contains('idempotency-key')),
    );
  });

  test('a second listen within 300 s makes no request', () async {
    final mock = serving(spotViewpointsJson());
    final r = repo(mock);
    await r.watchSpot('s1').first;
    clock = clock.add(const Duration(seconds: 299));
    final again = await r.watchSpot('s1').first;
    expect(again!.viewpoints, hasLength(2));
    expect(mock.calls, [_route]);
  });

  test('after 300 s it refetches', () async {
    final mock = serving(spotViewpointsJson());
    final r = repo(mock);
    await r.watchSpot('s1').first;
    clock = clock.add(const Duration(seconds: 300));
    await r.watchSpot('s1').first;
    expect(mock.calls, [_route, _route]);
  });

  test('a realtime event refetches after the debounce', () {
    fakeAsync((async) {
      final channel = FakeRealtimeChannel();
      final mock = serving(spotViewpointsJson());
      final seen = <SpotViewpoints?>[];
      final sub = repo(mock, channel: channel).watchSpot('s1').listen(seen.add);
      async.flushMicrotasks();
      async.elapse(const Duration(milliseconds: 10));
      expect(mock.calls, [_route]);
      channel.emit(
        const ChangeEvent(topic: 'spot:s1:viewpoints', kind: 'changed'),
      );
      async.elapse(const Duration(milliseconds: 299));
      expect(mock.calls, hasLength(1));
      async.elapse(const Duration(milliseconds: 5));
      async.flushMicrotasks();
      expect(mock.calls, [_route, _route]);
      expect(seen, hasLength(2));
      sub.cancel();
    });
  });

  test('404 answers null and drops the disk copy', () async {
    await cache.write('s1', spotViewpointsJson());
    final mock = MockApi({_route: (_) => (404, apiError('not_found'))});
    final events = await repo(mock).watchSpot('s1').take(2).toList();
    expect(events[0]!.fromDisk, isTrue);
    expect(events[1], isNull);
    expect(await cache.read('s1'), isNull);
  });

  test('404 answers null', () async {
    final mock = MockApi({_route: (_) => (404, apiError('not_found'))});
    expect(await repo(mock).watchSpot('s1').first, isNull);
  });

  test('a network error with a disk copy keeps it and adds no error', () async {
    await cache.write('s1', spotViewpointsJson());
    final mock = MockApi({_route: (_) => (500, apiError('internal'))});
    final events = <SpotViewpoints?>[];
    final errors = <Object>[];
    final done = Completer<void>();
    final sub = repo(mock)
        .watchSpot('s1')
        .listen(events.add, onError: errors.add);
    unawaited(
      Future<void>.delayed(const Duration(milliseconds: 200), done.complete),
    );
    await done.future;
    await sub.cancel();
    expect(errors, isEmpty);
    expect(events, isNotEmpty);
    expect(events.every((e) => e!.fromDisk), isTrue);
  });

  test('an error without any copy is reported', () async {
    final mock = MockApi({_route: (_) => (500, apiError('internal'))});
    expect(repo(mock).watchSpot('s1').first, throwsA(isA<ApiException>()));
  });
}
