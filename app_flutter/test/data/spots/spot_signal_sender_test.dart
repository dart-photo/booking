// test/data/spots/spot_signal_sender_test.dart
import 'dart:convert';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/spots/spot_signal_sender.dart';

import '../http/mock_api.dart';

List<Map<String, Object?>> _items(MockApi api, int request) =>
    ((jsonDecode(api.requests[request].body) as Map)['items'] as List)
        .cast<Map<String, Object?>>();

void main() {
  test('three impressions inside 10 s become one POST with 3 items', () {
    fakeAsync((async) {
      final api = MockApi({'POST /v1/spots/signals': (_) => (204, null)});
      final sender = SpotSignalSender(api.api());
      sender.startList('rules-v1');
      sender.impression('s1', 0);
      async.elapse(const Duration(seconds: 4));
      sender.impression('s2', 1);
      sender.impression('s3', 2);
      async.elapse(const Duration(seconds: 3));
      async.flushMicrotasks();
      expect(api.requests, isEmpty);
      async.elapse(const Duration(seconds: 4));
      async.flushMicrotasks();
      expect(api.calls, ['POST /v1/spots/signals']);
      expect(_items(api, 0), [
        {'spotId': 's1', 'kind': 'impression', 'rank': 0, 'algorithm': 'rules-v1'},
        {'spotId': 's2', 'kind': 'impression', 'rank': 1, 'algorithm': 'rules-v1'},
        {'spotId': 's3', 'kind': 'impression', 'rank': 2, 'algorithm': 'rules-v1'},
      ]);
      sender.dispose();
    });
  });

  test('a plain list sends no algorithm; click and book_start carry only spotId and kind', () {
    fakeAsync((async) {
      final api = MockApi({'POST /v1/spots/signals': (_) => (204, null)});
      final sender = SpotSignalSender(api.api());
      sender.startList(null);
      sender.impression('s1', 0);
      sender.click('s1');
      sender.bookStart('s1');
      async.elapse(const Duration(seconds: 11));
      async.flushMicrotasks();
      expect(_items(api, 0), [
        {'spotId': 's1', 'kind': 'impression', 'rank': 0},
        {'spotId': 's1', 'kind': 'click'},
        {'spotId': 's1', 'kind': 'book_start'},
      ]);
      sender.dispose();
    });
  });

  test('the same card is one impression per list; a new list counts again', () {
    fakeAsync((async) {
      final api = MockApi({'POST /v1/spots/signals': (_) => (204, null)});
      final sender = SpotSignalSender(api.api());
      sender.startList(null);
      sender.impression('s1', 0);
      sender.impression('s1', 0);
      sender.startList(null);
      sender.impression('s1', 0);
      async.elapse(const Duration(seconds: 11));
      async.flushMicrotasks();
      expect(_items(api, 0), hasLength(2));
      sender.dispose();
    });
  });

  test('a full batch flushes at once; no request carries more than 50', () {
    fakeAsync((async) {
      final api = MockApi({'POST /v1/spots/signals': (_) => (204, null)});
      final sender = SpotSignalSender(api.api());
      for (var i = 0; i < 120; i++) {
        sender.click('s$i');
      }
      async.flushMicrotasks();
      expect(
        api.requests.map((r) => (jsonDecode(r.body) as Map)['items'].length),
        [50, 50, 20],
      );
      async.elapse(const Duration(seconds: 11));
      async.flushMicrotasks();
      expect(api.requests, hasLength(3));
      sender.dispose();
    });
  });

  test('flush on pause sends what is queued right away', () {
    fakeAsync((async) {
      final api = MockApi({'POST /v1/spots/signals': (_) => (204, null)});
      final sender = SpotSignalSender(api.api());
      sender.click('s1');
      sender.flush();
      async.flushMicrotasks();
      expect(api.calls, ['POST /v1/spots/signals']);
      // Nothing left for the timer.
      async.elapse(const Duration(seconds: 11));
      async.flushMicrotasks();
      expect(api.requests, hasLength(1));
      sender.dispose();
    });
  });

  test('a failing request is dropped: no retry and nothing thrown', () {
    fakeAsync((async) {
      final api = MockApi({
        'POST /v1/spots/signals': (_) => (429, apiError('limit_exceeded')),
      });
      final sender = SpotSignalSender(api.api());
      sender.click('s1');
      async.elapse(const Duration(seconds: 11));
      async.flushMicrotasks();
      expect(api.requests, hasLength(1));
      async.elapse(const Duration(minutes: 5));
      async.flushMicrotasks();
      expect(api.requests, hasLength(1));
      // Still usable afterwards.
      sender.click('s2');
      async.elapse(const Duration(seconds: 11));
      async.flushMicrotasks();
      expect(api.requests, hasLength(2));
      expect(_items(api, 1), [
        {'spotId': 's2', 'kind': 'click'},
      ]);
      sender.dispose();
    });
  });

  test('a network error is dropped too', () {
    fakeAsync((async) {
      final api = MockApi({
        'POST /v1/spots/signals': (_) => throw Exception('offline'),
      });
      final sender = SpotSignalSender(api.api());
      sender.click('s1');
      async.elapse(const Duration(seconds: 11));
      async.flushMicrotasks();
      expect(api.requests, hasLength(1));
      sender.dispose();
    });
  });

  test('a disabled sender (Firebase) sends and queues nothing', () {
    fakeAsync((async) {
      final sender = SpotSignalSender.disabled();
      expect(sender.enabled, isFalse);
      sender.startList('rules-v1');
      sender.impression('s1', 0);
      sender.click('s1');
      sender.bookStart('s1');
      sender.flush();
      async.elapse(const Duration(seconds: 30));
      async.flushMicrotasks();
      sender.dispose();
    });
  });
}
