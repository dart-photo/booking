// test/data/spot_walks/http_spot_walks_repository_test.dart
import 'dart:async';
import 'dart:convert';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/http_spot_walks_repository.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';

import '../http/mock_api.dart';
import 'spot_walk_fixtures.dart';

void main() {
  HttpSpotWalksRepository repo(MockApi mock, [FakeRealtimeChannel? channel]) =>
      HttpSpotWalksRepository(
        mock.api(),
        channel: channel ?? FakeRealtimeChannel(),
      );

  Map<String, Object?> page(List<Object?> items, [String? next]) => {
    'items': items,
    'next': next,
  };

  group('submit', () {
    for (final status in [200, 201]) {
      test('$status answers the walk; the key is the clientId', () async {
        final mock = MockApi({
          'POST /v1/spot-walks': (_) => (status, spotWalkJson()),
        });
        final walk = await repo(
          mock,
        ).submit({'clientId': 'c1', 'kind': 'new_spot'}, clientId: 'c1');
        expect(walk.id, 'w1');
        final request = mock.requests.single;
        expect(request.headers['idempotency-key'], 'c1');
        expect(jsonDecode(request.body), {
          'clientId': 'c1',
          'kind': 'new_spot',
        });
      });
    }

    test('a refusal keeps the code of the server', () async {
      final mock = MockApi({
        'POST /v1/spot-walks': (_) => (422, apiError('phone_required')),
      });
      await expectLater(
        repo(mock).submit(const {}, clientId: 'c1'),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', 'phone_required'),
        ),
      );
    });

    test('waits 60 s for a slow network, then gives up', () {
      fakeAsync((async) {
        final never = Completer<http.Response>();
        final api = ApiClient(
          baseUrl: Uri.parse('http://api.test'),
          tokens: const StaticIdTokenSource('t'),
          client: MockClient((_) => never.future),
        );
        Object? error;
        HttpSpotWalksRepository(api, channel: FakeRealtimeChannel())
            .submit(const {}, clientId: 'c1')
            .then<void>((_) {}, onError: (Object e) => error = e);
        async.elapse(const Duration(seconds: 59));
        expect(error, isNull);
        async.elapse(const Duration(seconds: 2));
        expect(
          error,
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            ApiException.network,
          ),
        );
      });
    });
  });

  test('watchMine reads the first 20 and again on the topic of the user', () {
    fakeAsync((async) {
      final channel = FakeRealtimeChannel();
      final mock = MockApi({
        'GET /v1/me/spot-walks': (_) => (200, page([spotWalkJson()], 'n1')),
      });
      final seen = <SpotWalkPage>[];
      final sub = repo(mock, channel).watchMine('u1').listen(seen.add);
      async.elapse(const Duration(milliseconds: 10));
      expect(mock.requests.single.url.queryParameters, {'limit': '20'});
      expect(seen.single.next, 'n1');

      channel.emit(
        const ChangeEvent(topic: 'user:u2:spot_walks', kind: 'changed'),
      );
      async.elapse(const Duration(seconds: 1));
      expect(mock.requests, hasLength(1));

      channel.emit(
        const ChangeEvent(topic: 'user:u1:spot_walks', kind: 'changed'),
      );
      async.elapse(const Duration(seconds: 1));
      expect(mock.requests, hasLength(2));
      expect(seen, hasLength(2));
      sub.cancel();
      expect(channel.hasAnyListeners, isFalse);
    });
  });

  test('minePage sends the cursor of the page before', () async {
    final mock = MockApi({
      'GET /v1/me/spot-walks': (r) {
        expect(r.url.queryParameters, {'after': 'n1', 'limit': '20'});
        return (200, page([spotWalkJson({'id': 'w2'})]));
      },
    });
    final got = await repo(mock).minePage(after: 'n1');
    expect(got.items.single.id, 'w2');
    expect(got.next, isNull);
  });

  test('delete addresses the walk by its encoded id', () async {
    final mock = MockApi({
      'DELETE /v1/me/spot-walks/a%2Fb': (_) => (204, null),
    });
    await repo(mock).delete('a/b');
    expect(mock.calls, ['DELETE /v1/me/spot-walks/a%2Fb']);
  });

  test('watchRewards reads again on the topic of the user', () {
    fakeAsync((async) {
      final channel = FakeRealtimeChannel();
      var available = 1;
      final mock = MockApi({
        'GET /v1/me/fee-rewards': (_) => (
          200,
          feeRewardsJson(available: available),
        ),
      });
      final seen = <int>[];
      final sub = repo(
        mock,
        channel,
      ).watchRewards('u1').listen((r) => seen.add(r.available));
      async.elapse(const Duration(milliseconds: 10));
      available = 0;
      channel.emit(
        const ChangeEvent(topic: 'user:u1:fee_rewards', kind: 'changed'),
      );
      async.elapse(const Duration(seconds: 1));
      expect(seen, [1, 0]);
      sub.cancel();
    });
  });

  test('lookup sends the point in the body only, order kept', () async {
    final mock = MockApi({
      'POST /v1/spots/lookup': (_) => (
        200,
        {
          'items': [
            for (final id in ['s2', 's1'])
              {'spotId': id, 'name': id, 'walkNeeded': true, 'byBorder': true},
          ],
        },
      ),
    });
    final hits = await repo(mock).lookup(const MapPoint(lat: 1.5, lng: 2.5));
    expect(hits.map((h) => h.spotId), ['s2', 's1']);
    final request = mock.requests.single;
    expect(request.url.hasQuery, isFalse);
    expect(jsonDecode(request.body), {'lat': 1.5, 'lng': 2.5});
  });
}
