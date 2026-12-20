import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/events/event_chat.dart';
import 'package:photobooking/data/events/http_event_chat_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

import '../events/openapi_schema_check.dart';
import 'mock_api.dart';

Map<String, Object?> _msg(String id, String at, {String body = 'hi'}) => {
  'id': id,
  'chatId': 'event_e1',
  'senderId': 'u2',
  'type': 'text',
  'body': body,
  'image': null,
  'point': null,
  'system': null,
  'createdAt': at,
};

Map<String, Object?> _page(List<Object?> items, [String? next]) => {
  'items': items,
  'next': next,
};

Map<String, Object?> _chat() => {
  'id': 'event_e1',
  'eventId': 'e1',
  'title': 'Đi chụp hồ Gươm',
  'memberCount': 3,
  'moderators': ['u1'],
  'moderatorsOnly': false,
  'readOnlyAt': null,
  'lastMessageAt': null,
  'lastMessagePreview': null,
  'lastSenderId': null,
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

class _ChatUploader implements MediaUploader {
  ImagePurpose? purpose;
  String? path;

  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    this.purpose = purpose;
    path = storagePath;
    yield const UploadEvent.done(
      UploadedMedia(
        url: 'https://cdn.test/c.jpg',
        storagePath: 'f7',
        fileId: 'f7',
      ),
    );
  }

  @override
  Future<void> delete(String storagePath) async {}
}

void main() {
  late FakeRealtimeChannel channel;
  late _ChatUploader uploader;
  final contract = OpenApiSchemaCheck();

  setUp(() {
    channel = FakeRealtimeChannel();
    uploader = _ChatUploader();
  });

  HttpEventChatRepository make(MockApi mock) => HttpEventChatRepository(
    api: mock.api(),
    uid: 'u1',
    uploader: uploader,
    urls: FakeMediaUrlResolver(),
    channel: channel,
  );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  Map<String, Object?> bodyOf(MockApi mock, int i) =>
      jsonDecode(mock.requests[i].body) as Map<String, Object?>;

  test('fixtures conform to the contract', () {
    expect(contract.validate('GroupChat', _chat()), isEmpty);
    expect(
      contract.validate('ChatMessage', _msg('m1', '2026-12-02T00:00:00.000Z')),
      isEmpty,
    );
  });

  test('watchChat reads getEventChat and is null when refused', () async {
    final mock = MockApi({
      'GET /v1/events/e1/chat': (_) => (200, _chat()),
      'GET /v1/events/e2/chat': (_) => (403, apiError('permission_denied')),
    });
    final repo = make(mock);
    final chat = await repo.watchChat('e1').first;
    expect(chat?.title, 'Đi chụp hồ Gươm');
    expect(chat?.memberCount, 3);
    expect(await repo.watchChat('e2').first, isNull);
  });

  test('watchMe reads the member row, null for a stranger', () async {
    final mock = MockApi({
      'GET /v1/events/e1/chat/me': (_) => (
        200,
        {
          'me': {'role': 'moderator', 'mutedUntil': null, 'removed': false},
        },
      ),
      'GET /v1/events/e2/chat/me': (_) => (200, {'me': null}),
    });
    final repo = make(mock);
    expect((await repo.watchMe('e1').first)?.role, GroupRole.moderator);
    expect(await repo.watchMe('e2').first, isNull);
  });

  test('watchMembers follows next', () async {
    final mock = MockApi({
      'GET /v1/events/e1/chat/members': (r) {
        Map<String, Object?> m(String u) => {
          'uid': u,
          'role': 'member',
          'name': u,
          'avatarUrl': null,
          'mutedUntil': null,
          'removedByModerator': false,
        };
        return r.url.queryParameters['after'] == 'C1'
            ? (200, _page([m('u3')]))
            : (200, _page([m('u2')], 'C1'));
      },
    });
    final members = await make(mock).watchMembers('e1').first;
    expect(members.map((m) => m.uid), ['u2', 'u3']);
  });

  test('watchMessages emits oldest first and refetches on chat:event_e1', () async {
    var n = 0;
    final mock = MockApi({
      'GET /v1/chats/event_e1/messages': (_) {
        n++;
        return (
          200,
          _page([
            _msg('m2', '2026-12-02T00:00:02.000Z', body: 'two'),
            _msg('m1', '2026-12-02T00:00:01.000Z', body: 'one'),
            if (n > 1) _msg('m3', '2026-12-02T00:00:03.000Z'),
          ]),
        );
      },
    });
    final seen = <List<String>>[];
    final sub = make(mock)
        .watchMessages('e1')
        .listen((m) => seen.add([for (final x in m) x.id]));
    await settle();
    expect(seen.first, ['m1', 'm2']);
    expect(channel.listenersFor('chat:event_e1'), 1);
    channel.emit(const ChangeEvent(topic: 'chat:event_e1', kind: 'changed'));
    await settle();
    expect(seen.last.contains('m3'), isTrue);
    await sub.cancel();
  });

  test('olderMessages passes the oldest known cursor', () async {
    final mock = MockApi({
      'GET /v1/chats/event_e1/messages': (r) =>
          r.url.queryParameters['after'] == 'CUR'
          ? (200, _page([_msg('m0', '2026-12-02T00:00:00.000Z')]))
          : (
              200,
              _page([
                _msg('m2', '2026-12-02T00:00:02.000Z'),
                _msg('m1', '2026-12-02T00:00:01.000Z'),
              ], 'CUR'),
            ),
    });
    final repo = make(mock);
    final first = await repo.watchMessages('e1', limit: 2).first;
    final older = await repo.olderMessages(
      'e1',
      before: first.first.createdAt,
      limit: 2,
    );
    expect(older.map((m) => m.id), ['m0']);
    expect(mock.requests.last.url.queryParameters['after'], 'CUR');
  });

  test('watchLatestPin takes the newest pin and names its sender', () async {
    final mock = MockApi({
      'GET /v1/chats/event_e1/pins': (_) => (
        200,
        {
          'items': [
            _msg('m9', '2026-12-02T00:00:09.000Z', body: 'Tập trung 6h'),
          ],
        },
      ),
      'GET /v1/events/e1/chat/members': (_) => (
        200,
        _page([
          {
            'uid': 'u2',
            'role': 'moderator',
            'name': 'Lan',
            'avatarUrl': null,
            'mutedUntil': null,
            'removedByModerator': false,
          },
        ]),
      ),
    });
    final pin = await make(mock).watchLatestPin('e1').first;
    expect(pin?.messageId, 'm9');
    expect(pin?.body, 'Tập trung 6h');
    expect(pin?.senderName, 'Lan');
  });

  test('watchLatestPin pages members once per pin, not per chat event', () async {
    final mock = MockApi({
      'GET /v1/chats/event_e1/pins': (_) => (
        200,
        {
          'items': [_msg('m9', '2026-12-02T00:00:09.000Z', body: 'Tập trung')],
        },
      ),
      'GET /v1/events/e1/chat/members': (_) => (
        200,
        _page([
          {
            'uid': 'u2',
            'role': 'moderator',
            'name': 'Lan',
            'avatarUrl': null,
            'mutedUntil': null,
            'removedByModerator': false,
          },
        ]),
      ),
    });
    final seen = <String?>[];
    final sub = make(mock)
        .watchLatestPin('e1')
        .listen((p) => seen.add(p?.senderName));
    await settle();
    for (var i = 0; i < 3; i++) {
      channel.emit(const ChangeEvent(topic: 'chat:event_e1', kind: 'changed'));
      await settle();
    }
    await sub.cancel();
    expect(seen, isNotEmpty);
    expect(seen.every((n) => n == 'Lan'), isTrue);
    final memberCalls = mock.requests
        .where((r) => r.url.path == '/v1/events/e1/chat/members')
        .toList();
    expect(memberCalls, hasLength(1));
    expect(memberCalls.single.url.queryParameters['limit'], '100');
  });

  test('sendText posts clientId and body', () async {
    final mock = MockApi({
      'POST /v1/events/e1/chat/messages': (_) => (
        200,
        {'id': 'c1', 'message': _msg('c1', '2026-12-02T00:00:00.000Z')},
      ),
    });
    await make(mock).sendText('e1', 'xin chào', clientId: 'c1');
    expect(bodyOf(mock, 0), {
      'clientId': 'c1',
      'type': 'text',
      'body': 'xin chào',
    });
    expect(
      contract.validate('SendMessageRequest', bodyOf(mock, 0)),
      isEmpty,
    );
  });

  for (final c in {
    'limit_exceeded': ChatErrorCode.limitExceeded,
    'not_eligible': ChatErrorCode.notEligible,
    'permission_denied': ChatErrorCode.permissionDenied,
  }.entries) {
    test('${c.key} maps to ChatException', () async {
      final mock = MockApi({
        'POST /v1/events/e1/chat/messages': (_) => (
          c.key == 'limit_exceeded' ? 429 : 403,
          apiError(c.key),
        ),
      });
      await expectLater(
        make(mock).sendText('e1', 'x', clientId: 'c1'),
        throwsA(
          isA<ChatException>().having((e) => e.code, 'code', c.value),
        ),
      );
    });
  }

  test('sendLocation posts the point', () async {
    final mock = MockApi({
      'POST /v1/events/e1/chat/messages': (_) => (
        200,
        {'id': 'c2', 'message': _msg('c2', '2026-12-02T00:00:00.000Z')},
      ),
    });
    await make(mock).sendLocation(
      'e1',
      (lat: 21.0, lng: 105.8),
      clientId: 'c2',
    );
    expect(bodyOf(mock, 0)['point'], {'lat': 21.0, 'lng': 105.8});
    expect(bodyOf(mock, 0)['type'], 'location');
  });

  test('moderate posts the action', () async {
    final mock = MockApi({
      'POST /v1/events/e1/chat/moderation': (_) => (204, null),
    });
    await make(mock).moderate('e1', const MuteMember('u2', minutes: 60));
    expect(bodyOf(mock, 0), {'action': 'mute', 'userId': 'u2', 'minutes': 60});
    expect(
      contract.validate('ModerateEventChatRequest', bodyOf(mock, 0)),
      isEmpty,
    );
  });

  test('announce retried with one clientId posts once', () async {
    final mock = MockApi({
      'POST /v1/events/e1/chat/announcements': (_) => (
        200,
        {'messageId': 'a1'},
      ),
    });
    final repo = make(mock);
    await repo.announce('e1', 'Họp 6h', clientId: 'a1');
    await repo.announce('e1', 'Họp 6h', clientId: 'a1');
    expect(bodyOf(mock, 0), {'clientId': 'a1', 'text': 'Họp 6h'});
    expect(bodyOf(mock, 1), bodyOf(mock, 0));
    expect(
      contract.validate('EventAnnouncementRequest', bodyOf(mock, 0)),
      isEmpty,
    );
  });

  test('markRead sends PUT and ignores failures', () async {
    final mock = MockApi({
      'PUT /v1/chats/event_e1/read': (_) => (500, apiError('internal')),
    });
    await make(mock).markRead('e1');
    expect(mock.calls, ['PUT /v1/chats/event_e1/read']);
  });

  test('sendImage returns after upload, complete and post', () async {
    final mock = MockApi({
      'POST /v1/events/e1/chat/messages': (_) => (
        200,
        {'id': 'c3', 'message': _msg('c3', '2026-12-02T00:00:00.000Z')},
      ),
    });
    await make(mock).sendImage(
      'e1',
      const PickedImage(path: '/tmp/x.jpg', name: 'x.jpg'),
      clientId: 'c3',
    );
    expect(uploader.purpose, ImagePurpose.chat);
    expect(bodyOf(mock, 0), {
      'clientId': 'c3',
      'type': 'image',
      'fileId': 'f7',
    });
  });
}
