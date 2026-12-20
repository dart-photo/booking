import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/chat/http_chat_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/media/upload_rejected.dart';

import '../http/mock_api.dart';

Map<String, Object?> _chat(String id, {String? lastMessageAt}) => {
  'id': id,
  'kind': 'inquiry',
  'customerId': 'u1',
  'photographerId': 'p1',
  'assigneeId': null,
  'bookingId': null,
  'bookingStatus': null,
  'jobId': null,
  'startedBy': 'customer',
  'photographerRepliedAt': null,
  'customerMessagesBeforeReply': 0,
  'lastMessageAt': lastMessageAt ?? '2026-11-02T03:04:05.000Z',
  'lastMessagePreview': 'hi',
  'lastSenderId': 'u1',
  'readOnlyAt': null,
  'blockedAt': null,
  'rescheduleUsed': false,
  'createdAt': '2026-11-01T00:00:00.000Z',
  'updatedAt': '2026-11-02T03:04:05.000Z',
};

Map<String, Object?> _msg(String id, String at, {String body = 'x'}) => {
  'id': id,
  'chatId': 'c1',
  'senderId': 'u1',
  'type': 'text',
  'body': body,
  'image': null,
  'point': null,
  'system': null,
  'createdAt': at,
};

class _FileIdUploader implements MediaUploader {
  UploadRejected? rejection;
  ({String storagePath, ImagePurpose purpose, String? chatId})? last;
  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    last = (storagePath: storagePath, purpose: purpose, chatId: chatId);
    final r = rejection;
    if (r != null) throw r;
    yield const UploadEvent.progress(0.5);
    yield const UploadEvent.done(
      UploadedMedia(
        url: 'https://cdn.test/f9.jpg',
        storagePath: 'f9',
        fileId: 'f9',
      ),
    );
  }

  @override
  Future<void> delete(String storagePath) async {}
}

void main() {
  late FakeRealtimeChannel channel;
  late _FileIdUploader uploader;

  HttpChatRepository make(MockApi mock, {String? uid = 'u1'}) =>
      HttpChatRepository(
        api: mock.api(),
        uid: uid,
        mediaUploader: uploader,
        channel: channel,
      );

  setUp(() {
    channel = FakeRealtimeChannel();
    uploader = _FileIdUploader();
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('watchMyChats emits the list, refetches once for two events within 300 ms and after a reconnect', () async {
    var n = 0;
    final mock = MockApi({
      'GET /v1/chats': (_) {
        n++;
        return (
          200,
          {
            'items': [
              {'chat': _chat('c$n'), 'unreadCount': n},
            ],
            'next': null,
          },
        );
      },
    });
    final seen = <List<ChatListItem>>[];
    final sub = make(mock).watchMyChats().listen(seen.add);
    await settle();
    expect(seen.single.single.thread.id, 'c1');
    expect(seen.single.single.unreadCount, 1);

    channel.emit(const ChangeEvent(topic: 'user:u1:chats', kind: 'changed'));
    channel.emit(const ChangeEvent(topic: 'user:u1:chats', kind: 'changed'));
    await settle();
    expect(seen.length, 2);
    expect(seen.last.single.thread.id, 'c2');

    channel.emit(
      const ChangeEvent(topic: 'user:u1:chats', kind: 'reconnected'),
    );
    await settle();
    expect(seen.length, 3);
    expect(mock.requests.first.url.queryParameters['limit'], '50');
    await sub.cancel();
  });

  test('list calls send includeGroups=true', () async {
    final mock = MockApi({
      'GET /v1/chats': (_) => (200, {'items': <Object?>[], 'next': null}),
    });
    await make(mock).watchMyChats().first;
    expect(mock.requests.single.url.queryParameters['includeGroups'], 'true');
  });

  test('members GETs /members with includeFormer and parses the list', () async {
    final mock = MockApi({
      'GET /v1/chats/g1/members': (_) => (
        200,
        {
          'items': [
            {
              'userId': 'u1',
              'displayName': 'Lan',
              'avatarUrl': null,
              'role': 'owner',
              'side': 'studio',
              'joinedAt': '2026-11-01T00:00:00.000Z',
              'removedAt': null,
            },
          ],
        },
      ),
    });
    final repo = make(mock);
    final out = await repo.members('g1');
    expect(out.single.displayName, 'Lan');
    expect(out.single.role, ChatMemberRole.owner);
    expect(mock.requests.single.url.queryParameters['includeFormer'], 'true');
    await repo.members('g1', includeFormer: false);
    expect(mock.requests.last.url.queryParameters['includeFormer'], 'false');
  });

  test('members of a chat the user left is permissionDenied', () async {
    final mock = MockApi({
      'GET /v1/chats/g1/members': (_) => (403, apiError('permission_denied')),
    });
    await expectLater(
      make(mock).members('g1'),
      throwsA(
        isA<ChatException>().having(
          (e) => e.code,
          'code',
          ChatErrorCode.permissionDenied,
        ),
      ),
    );
  });

  test('leaveGroup POSTs /leave and accepts 204', () async {
    final mock = MockApi({
      'POST /v1/chats/g1/leave': (_) => (204, null),
      'POST /v1/chats/g2/leave': (_) => (409, apiError('not_eligible')),
    });
    final repo = make(mock);
    await repo.leaveGroup('g1');
    expect(mock.calls, ['POST /v1/chats/g1/leave']);
    await expectLater(
      repo.leaveGroup('g2'),
      throwsA(
        isA<ChatException>().having(
          (e) => e.code,
          'code',
          ChatErrorCode.notEligible,
        ),
      ),
    );
  });

  test('a locked group refuses a phone number with contactLeak', () async {
    final mock = MockApi({
      'POST /v1/chats/g1/messages': (_) => (
        422,
        apiError('contact_leak'),
      ),
    });
    await expectLater(
      make(mock).sendText('g1', '0901', clientId: 'k'),
      throwsA(
        isA<ChatException>().having(
          (e) => e.code,
          'code',
          ChatErrorCode.contactLeak,
        ),
      ),
    );
  });

  test(
    'watchMyChats of a signed-out user is empty and calls nothing',
    () async {
      final mock = MockApi();
      final out = await make(mock, uid: null).watchMyChats().first;
      expect(out, isEmpty);
      expect(mock.requests, isEmpty);
    },
  );

  test(
    'watchThread maps a chat, and not_found and permission_denied to null',
    () async {
      final mock = MockApi({
        'GET /v1/chats/c1': (_) => (200, _chat('c1')),
        'GET /v1/chats/gone': (_) => (404, apiError('not_found')),
        'GET /v1/chats/nope': (_) => (403, apiError('permission_denied')),
      });
      final repo = make(mock);
      expect((await repo.watchThread('c1').first)?.id, 'c1');
      expect(await repo.watchThread('gone').first, isNull);
      expect(await repo.watchThread('nope').first, isNull);
    },
  );

  test('watchMessages emits oldest first; an event on chat:<id> adds the new message', () async {
    var round = 0;
    final mock = MockApi({
      'GET /v1/chats/c1/messages': (_) {
        round++;
        return (
          200,
          {
            'items': [
              if (round > 1) _msg('m3', '2026-11-02T00:03:00.000Z'),
              _msg('m2', '2026-11-02T00:02:00.000Z'),
              _msg('m1', '2026-11-02T00:01:00.000Z'),
            ],
            'next': null,
          },
        );
      },
    });
    final seen = <List<String>>[];
    final sub = make(mock)
        .watchMessages('c1', limit: 20)
        .listen((l) => seen.add([for (final m in l) m.id]));
    await settle();
    expect(seen.single, ['m1', 'm2']);
    expect(mock.requests.single.url.queryParameters['limit'], '20');

    channel.emit(const ChangeEvent(topic: 'chat:c1', kind: 'changed'));
    await settle();
    expect(seen.last, ['m1', 'm2', 'm3']);
    await sub.cancel();
  });

  test('a photo keeps its first signed URL across refetches (no reload on every message)', () async {
    var round = 0;
    Map<String, Object?> photo(String url) => {
      ..._msg('i1', '2026-11-02T00:01:00.000Z'),
      'type': 'image',
      'body': null,
      'image': {'fileId': 'f1', 'url': url},
    };
    final mock = MockApi({
      'GET /v1/chats/c1/messages': (_) {
        round++;
        return (
          200,
          {
            'items': [
              if (round > 1) _msg('m2', '2026-11-02T00:02:00.000Z'),
              photo('https://s3.test/f1.jpg?sig=$round'),
            ],
            'next': null,
          },
        );
      },
    });
    final seen = <List<String?>>[];
    final sub = make(mock)
        .watchMessages('c1')
        .listen((l) => seen.add([for (final m in l) m.imageUrl]));
    await settle();
    channel.emit(const ChangeEvent(topic: 'chat:c1', kind: 'changed'));
    await settle();
    expect(seen.first, ['https://s3.test/f1.jpg?sig=1']);
    expect(seen.last, ['https://s3.test/f1.jpg?sig=1', null]);
    await sub.cancel();
  });

  test('olderMessages pages back with the server cursor of the oldest known message', () async {
    final mock = MockApi({
      'GET /v1/chats/c1/messages': (r) {
        final after = r.url.queryParameters['after'];
        if (after == null) {
          return (
            200,
            {
              'items': [
                _msg('m3', '2026-11-02T00:03:00.000Z'),
                _msg('m2', '2026-11-02T00:02:00.000Z'),
              ],
              'next': '1000:m2',
            },
          );
        }
        expect(after, '1000:m2');
        return (
          200,
          {
            'items': [_msg('m1', '2026-11-02T00:01:00.000Z')],
            'next': null,
          },
        );
      },
    });
    final repo = make(mock);
    final first = await repo.watchMessages('c1', limit: 2).first;
    expect(first.map((m) => m.id), ['m2', 'm3']);

    final older = await repo.olderMessages(
      'c1',
      before: first.first.createdAt,
      limit: 2,
    );
    expect(older.map((m) => m.id), ['m1']);

    final none = await repo.olderMessages(
      'c1',
      before: older.first.createdAt,
      limit: 2,
    );
    expect(none, isEmpty);
    expect(mock.requests.length, 2);
  });

  test('sendText posts clientId and body to /v1/chats/{id}/messages', () async {
    final mock = MockApi({
      'POST /v1/chats/c1/messages': (_) => (
        200,
        {'id': 'k1', 'message': _msg('k1', '2026-11-02T00:01:00.000Z')},
      ),
    });
    await make(mock).sendText('c1', 'xin chào', clientId: 'k1');
    final req = mock.requests.single;
    expect(jsonDecode(req.body), {
      'clientId': 'k1',
      'type': 'text',
      'body': 'xin chào',
    });
  });

  test(
    'sendLocation posts the point; sendImagePath posts {type:image, fileId}',
    () async {
      final mock = MockApi({
        'POST /v1/chats/c1/messages': (_) => (
          200,
          {'id': 'k', 'message': _msg('k', '2026-11-02T00:01:00.000Z')},
        ),
      });
      final repo = make(mock);
      await repo.sendLocation('c1', (lat: 10.5, lng: 106.5), clientId: 'k2');
      await repo.sendImagePath('c1', 'f9', clientId: 'k3');
      expect(jsonDecode(mock.requests[0].body), {
        'clientId': 'k2',
        'type': 'location',
        'point': {'lat': 10.5, 'lng': 106.5},
      });
      expect(jsonDecode(mock.requests[1].body), {
        'clientId': 'k3',
        'type': 'image',
        'fileId': 'f9',
      });
    },
  );

  test(
    'uploadChatImage uploads with purpose chat and returns the file id',
    () async {
      final id = await make(MockApi()).uploadChatImage(
        'c1',
        const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
        clientId: 'k4',
      );
      expect(id, 'f9');
      expect(uploader.last!.purpose, ImagePurpose.chat);
      // be#84: the server needs the chat to know whether contact is locked.
      expect(uploader.last!.chatId, 'c1');
    },
  );

  test('uploadChatImage maps a refused photo to a typed chat error', () async {
    uploader.rejection = UploadRejected.suspended(DateTime.utc(2026, 12, 20, 13));
    await expectLater(
      make(MockApi()).uploadChatImage(
        'c1',
        const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
        clientId: 'k5',
      ),
      throwsA(
        isA<ChatException>()
            .having((e) => e.code, 'code', ChatErrorCode.uploadSuspended)
            .having((e) => e.until, 'until', DateTime.utc(2026, 12, 20, 13)),
      ),
    );
    uploader.rejection = const UploadRejected.contactInfo();
    await expectLater(
      make(MockApi()).uploadChatImage(
        'c1',
        const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
        clientId: 'k6',
      ),
      throwsA(
        isA<ChatException>().having(
          (e) => e.code,
          'code',
          ChatErrorCode.imageContact,
        ),
      ),
    );
  });

  test(
    'markRead sends PUT /v1/chats/{id}/read and swallows failures',
    () async {
      final mock = MockApi({
        'PUT /v1/chats/c1/read': (_) => (200, {'read': true}),
        'PUT /v1/chats/c2/read': (_) => (500, apiError('internal')),
      });
      final repo = make(mock);
      await repo.markRead('c1');
      await repo.markRead('c2');
      expect(mock.calls, ['PUT /v1/chats/c1/read', 'PUT /v1/chats/c2/read']);
    },
  );

  test('openInquiry returns the chat id', () async {
    final mock = MockApi({
      'POST /v1/chats/inquiries': (r) {
        expect(jsonDecode((r).body), {'photographerId': 'p1'});
        return (200, {'chatId': 'u1_p1', 'created': true});
      },
    });
    expect(await make(mock).openInquiry('p1'), 'u1_p1');
  });

  test('API codes become ChatException codes', () async {
    const table = {
      (409, 'limit_exceeded'): ChatErrorCode.limitExceeded,
      (409, 'not_eligible'): ChatErrorCode.notEligible,
      (403, 'permission_denied'): ChatErrorCode.permissionDenied,
      (404, 'not_found'): ChatErrorCode.notFound,
      (409, 'conflict'): ChatErrorCode.conflict,
      (409, 'day_taken'): ChatErrorCode.dayTaken,
      (400, 'invalid_argument'): ChatErrorCode.invalidArgument,
      (403, 'blocked'): ChatErrorCode.blocked,
      (500, 'internal'): ChatErrorCode.unknown,
    };
    for (final MapEntry(key: (status, code), value: expected)
        in table.entries) {
      final mock = MockApi({
        'POST /v1/chats/c1/messages': (_) => (status, apiError(code)),
      });
      await expectLater(
        make(mock).sendText('c1', 'x', clientId: 'k'),
        throwsA(isA<ChatException>().having((e) => e.code, code, expected)),
        reason: code,
      );
    }
  });

  test('a dropped connection is ChatErrorCode.network', () async {
    final mock = MockApi({
      'POST /v1/chats/c1/messages': (_) => throw http.ClientException('down'),
    });
    await expectLater(
      make(mock).sendText('c1', 'x', clientId: 'k'),
      throwsA(
        isA<ChatException>().having(
          (e) => e.code,
          'code',
          ChatErrorCode.network,
        ),
      ),
    );
  });

  test('proposeReschedule posts day, start and clientId to the booking', () async {
    final mock = MockApi({
      'POST /v1/bookings/b1/reschedule-proposals': (r) {
        expect(jsonDecode(r.body), {
          'day': '2026-12-01',
          'start': '09:00',
          'clientId': 'k1',
        });
        return (201, {'messageId': 'k1', 'chatId': 'c1'});
      },
    });
    await make(mock).proposeReschedule(
      'b1',
      day: '2026-12-01',
      start: '09:00',
      clientId: 'k1',
    );
    expect(mock.calls, ['POST /v1/bookings/b1/reschedule-proposals']);
  });

  test('answerReschedule posts accept to the message', () async {
    final bodies = <Object?>[];
    final mock = MockApi({
      'POST /v1/chats/c1/messages/m1/answer': (r) {
        bodies.add(jsonDecode(r.body));
        return (200, {'answer': bodies.length == 1 ? 'accepted' : 'declined'});
      },
    });
    final repo = make(mock);
    await repo.answerReschedule('c1', 'm1', accept: true);
    await repo.answerReschedule('c1', 'm1', accept: false);
    expect(bodies, [
      {'accept': true},
      {'accept': false},
    ]);
  });

  test('reschedule refusals become ChatException codes', () async {
    const table = {
      (409, 'day_taken'): ChatErrorCode.dayTaken,
      (409, 'conflict'): ChatErrorCode.conflict,
      (403, 'not_eligible'): ChatErrorCode.notEligible,
      (403, 'permission_denied'): ChatErrorCode.permissionDenied,
      (404, 'not_found'): ChatErrorCode.notFound,
      (400, 'invalid_argument'): ChatErrorCode.invalidArgument,
      (409, 'a_future_code'): ChatErrorCode.unknown,
    };
    for (final MapEntry(key: (status, code), value: expected)
        in table.entries) {
      final mock = MockApi({
        'POST /v1/bookings/b1/reschedule-proposals': (_) =>
            (status, apiError(code)),
        'POST /v1/chats/c1/messages/m1/answer': (_) => (status, apiError(code)),
      });
      final repo = make(mock);
      await expectLater(
        repo.proposeReschedule('b1', day: '2026-12-01', start: '09:00', clientId: 'k'),
        throwsA(isA<ChatException>().having((e) => e.code, code, expected)),
        reason: code,
      );
      await expectLater(
        repo.answerReschedule('c1', 'm1', accept: true),
        throwsA(isA<ChatException>().having((e) => e.code, code, expected)),
        reason: code,
      );
    }
  });
}
