// test/data/http/mock_api.dart
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/app_check/app_check_token_source.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';

typedef MockHandler = (int, Object?) Function(http.Request request);

http.Response jsonResponse(int status, Object? body) => body == null
    ? http.Response('', status)
    : http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );

Map<String, Object?> apiError(String code) => {
  'code': code,
  'message': code,
  'requestId': 'req-1',
};

/// A tiny in-memory API: handlers keyed by "METHOD /path"; anything else is
/// the server's not_found envelope. Records every request.
class MockApi {
  MockApi([Map<String, MockHandler>? routes]) : routes = routes ?? {};
  final Map<String, MockHandler> routes;
  final requests = <http.Request>[];

  late final MockClient client = MockClient((request) async {
    requests.add(request);
    final handler = routes['${request.method} ${request.url.path}'];
    if (handler == null) return jsonResponse(404, apiError('not_found'));
    final (status, body) = handler(request);
    return jsonResponse(status, body);
  });

  ApiClient api({
    IdTokenSource tokens = const StaticIdTokenSource('t0'),
    AppCheckTokenSource appCheck = const NoAppCheckTokenSource(),
  }) => ApiClient(
    baseUrl: Uri.parse('http://api.test'),
    tokens: tokens,
    appCheck: appCheck,
    client: client,
  );

  List<String> get calls => [
    for (final r in requests) '${r.method} ${r.url.path}',
  ];
}

class FakeRealtimeChannel implements RealtimeChannel {
  final Map<String, List<StreamController<ChangeEvent>>> _topicControllers = {};

  int listenersFor(String topic) => _topicControllers[topic]?.length ?? 0;

  bool get hasAnyListeners =>
      _topicControllers.values.any((list) => list.isNotEmpty);

  @override
  Stream<ChangeEvent> on(String topic) {
    late final StreamController<ChangeEvent> controller;
    controller = StreamController<ChangeEvent>(
      onListen: () {
        _topicControllers.putIfAbsent(topic, () => []).add(controller);
      },
      onCancel: () {
        _topicControllers[topic]?.remove(controller);
      },
    );
    return controller.stream;
  }

  void emit(ChangeEvent event) {
    final list = _topicControllers[event.topic];
    if (list != null) {
      for (final c in list.toList()) {
        c.add(event);
      }
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
