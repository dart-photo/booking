// test/data/http/http_support_repository_test.dart
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, DebugPrintCallback;
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/support/http_support_repository.dart';
import 'package:photobooking/data/support/support_repository.dart';
import 'package:photobooking/data/support/support_thread.dart';

import 'mock_api.dart';

Map<String, Object?> _msg(String id, String at) => {
  'id': id,
  'threadId': 't1',
  'senderId': 'u1',
  'senderRole': 'user',
  'senderName': 'Lan',
  'body': 'hi $id',
  'createdAt': at,
};

void main() {
  late FakeRealtimeChannel channel;
  late DebugPrintCallback savedPrint;
  late List<String> logs;
  setUp(() {
    channel = FakeRealtimeChannel();
    logs = [];
    savedPrint = debugPrint;
    debugPrint = (m, {wrapWidth}) => logs.add(m ?? '');
  });
  tearDown(() => debugPrint = savedPrint);

  HttpSupportRepository make(MockApi mock) =>
      HttpSupportRepository(api: mock.api(), channel: channel);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('helpThreadIdFor is help_<uid>', () {
    expect(make(MockApi()).helpThreadIdFor('u1'), 'help_u1');
  });

  test('send without threadId posts and returns the threadId', () async {
    final mock = MockApi({
      'POST /v1/support/messages': (_) =>
          (200, {'threadId': 'help_u1', 'messageId': 'c1'}),
    });
    final id = await make(mock).send(text: 'xin chào', clientId: 'c1');
    expect(id, 'help_u1');
    expect(jsonDecode(mock.requests.single.body), {
      'clientId': 'c1',
      'text': 'xin chào',
    });
  });

  test('send in a thread carries threadId; limit_exceeded is SupportError', () async {
    final mock = MockApi({
      'POST /v1/support/messages': (_) => (429, apiError('limit_exceeded')),
    });
    await expectLater(
      make(mock).send(threadId: 'dispute_d1', text: 'x', clientId: 'c2'),
      throwsA(isA<SupportError>().having((e) => e.code, 'code', 'limit_exceeded')),
    );
    expect((jsonDecode(mock.requests.single.body) as Map)['threadId'], 'dispute_d1');
  });

  test('watchMessages uses ?limit=30, emits oldest first and refetches on support:t1', () async {
    var n = 0;
    final mock = MockApi({
      'GET /v1/support/threads/t1/messages': (_) {
        n++;
        return (
          200,
          {
            'items': [
              _msg('m${n}b', '2026-11-02T00:00:02.000Z'),
              _msg('m${n}a', '2026-11-02T00:00:01.000Z'),
            ],
            'next': null,
          },
        );
      },
    });
    final seen = <List<SupportMessage>>[];
    final sub = make(mock).watchMessages('t1').listen(seen.add);
    await settle();
    expect(mock.requests.single.url.queryParameters, {'limit': '30'});
    expect(seen.single.map((m) => m.id), ['m1a', 'm1b']);
    channel.emit(const ChangeEvent(topic: 'support:t1', kind: 'changed'));
    await settle();
    expect(seen.last.map((m) => m.id), ['m2a', 'm2b']);
    await sub.cancel();
  });

  test('watchMessages keeps good rows and reports a bad one', () async {
    final bad = _msg('x', '2026-11-02T00:00:00.000Z')..remove('body');
    final mock = MockApi({
      'GET /v1/support/threads/t1/messages': (_) => (
        200,
        {
          'items': [_msg('m1', '2026-11-02T00:00:01.000Z'), bad],
          'next': null,
        },
      ),
    });
    final list = await make(mock).watchMessages('t1', limit: 10).first;
    expect(list.map((m) => m.id), ['m1']);
    expect(logs.single, startsWith('support messages: dropped row'));
  });

  test('watchThread is null until the help thread exists (permission_denied) and then the thread', () async {
    var exists = false;
    final mock = MockApi({
      'GET /v1/support/threads/help_u1': (_) => exists
          ? (
              200,
              {
                'id': 'help_u1',
                'kind': 'help',
                'disputeId': null,
                'status': 'open',
                'lastMessageAt': null,
                'lastMessagePreview': null,
                'lastSenderRole': null,
                'createdAt': '2026-11-01T00:00:00.000Z',
                'updatedAt': '2026-11-01T00:00:00.000Z',
              },
            )
          : (403, apiError('permission_denied')),
    });
    final seen = <SupportThread?>[];
    final sub = make(mock).watchThread('help_u1').listen(seen.add);
    await settle();
    expect(seen, [null]);
    exists = true;
    channel.emit(const ChangeEvent(topic: 'support:help_u1', kind: 'changed'));
    await settle();
    expect(seen.last!.id, 'help_u1');
    await sub.cancel();
  });
}
