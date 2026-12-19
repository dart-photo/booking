import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/chat/chat_wire.dart';
import 'package:photobooking/data/chat/firestore_chat_repository.dart';
import 'package:photobooking/data/http/api_client.dart';

void main() {
  final t0 = DateTime.utc(2026, 11, 2, 3, 4, 5);
  final t1 = DateTime.utc(2026, 11, 3, 4, 5, 6);

  Map<String, Object?> serverChat() => {
    'id': 'c1_p1',
    'kind': 'booking',
    'customerId': 'c1',
    'photographerId': 'p1',
    'assigneeId': 'a1',
    'bookingId': 'b1',
    'bookingStatus': 'confirmed',
    'jobId': 'j1',
    'startedBy': 'customer',
    'photographerRepliedAt': t0.toIso8601String(),
    'customerMessagesBeforeReply': 2,
    'lastMessageAt': t1.toIso8601String(),
    'lastMessagePreview': 'Xin chào',
    'lastSenderId': 'c1',
    'readOnlyAt': null,
    'blockedAt': null,
    'rescheduleUsed': true,
    'createdAt': t0.toIso8601String(),
    'updatedAt': t1.toIso8601String(),
  };

  test(
    'ChatThread from a server sample equals the Firestore mapping',
    () async {
      final db = FakeFirebaseFirestore();
      await db.doc('chats/c1_p1').set({
        'kind': 'booking',
        'customerId': 'c1',
        'photographerId': 'p1',
        'assigneeId': 'a1',
        'bookingId': 'b1',
        'bookingStatus': 'confirmed',
        'jobId': 'j1',
        'photographerRepliedAt': t0,
        'customerMessagesBeforeReply': 2,
        'lastMessageAt': t1,
        'lastMessagePreview': 'Xin chào',
        'lastSenderId': 'c1',
        'rescheduleUsed': true,
        'createdAt': t0,
        'updatedAt': t1,
      });
      final fromFirestore = chatThreadFromFirestore(
        await db.doc('chats/c1_p1').get(),
      );
      final fromJson = chatThreadFromJson(serverChat());

      // Firestore hands out local times, the wire UTC: same instants.
    for (final (a, b) in [
      (fromJson.photographerRepliedAt, fromFirestore.photographerRepliedAt),
      (fromJson.lastMessageAt, fromFirestore.lastMessageAt),
      (fromJson.createdAt, fromFirestore.createdAt),
      (fromJson.updatedAt, fromFirestore.updatedAt),
    ]) {
      expect(a, b!.toUtc());
    }
    expect(
      fromJson.copyWith(
        photographerRepliedAt: fromFirestore.photographerRepliedAt,
        lastMessageAt: fromFirestore.lastMessageAt,
        createdAt: fromFirestore.createdAt,
        updatedAt: fromFirestore.updatedAt,
      ),
      fromFirestore,
    );
      expect(fromJson.lastMessageAt!.isUtc, isTrue);
      expect(fromJson.readOnlyAt, isNull);
    },
  );

  test('an empty assigneeId and an unknown kind read like Firestore', () {
    final t = chatThreadFromJson({
      ...serverChat(),
      'assigneeId': '',
      'kind': 'event_group',
    });
    expect(t.assigneeId, isNull);
    expect(t.kind, ChatKind.inquiry);
  });

  test('a group chat: title, memberCount, contactLocked, no customer', () {
    final t = chatThreadFromJson({
      ...serverChat(),
      'id': 'group_01',
      'kind': 'group',
      'customerId': null,
      'bookingId': null,
      'title': 'Ekip cưới',
      'memberCount': 4,
      'contactLocked': true,
    });
    expect(t.kind, ChatKind.group);
    expect(t.customerId, '');
    expect(t.title, 'Ekip cưới');
    expect(t.memberCount, 4);
    expect(t.contactLocked, isTrue);
    expect(chatThreadFromJson(serverChat()).title, isNull);
    expect(chatThreadFromJson(serverChat()).contactLocked, isNull);
  });

  test('a 1-1 chat without a customer is still malformed', () {
    expect(
      () => chatThreadFromJson({...serverChat(), 'customerId': null}),
      throwsA(isA<ApiException>()),
    );
  });

  test('ChatMember: role, side, joinedAt, removedAt', () {
    final m = chatMemberFromJson({
      'userId': 'u1',
      'displayName': 'Lan',
      'avatarUrl': null,
      'role': 'owner',
      'side': 'studio',
      'joinedAt': t0.toIso8601String(),
      'removedAt': t1.toIso8601String(),
    });
    expect(m.userId, 'u1');
    expect(m.displayName, 'Lan');
    expect(m.avatarUrl, isNull);
    expect(m.role, ChatMemberRole.owner);
    expect(m.side, ChatMemberSide.studio);
    expect(m.joinedAt, t0);
    expect(m.removedAt, t1);
    expect(m.isFormer, isTrue);
    final c = chatMemberFromJson({
      'userId': 'u2',
      'displayName': 'Khách',
      'avatarUrl': 'https://cdn.test/a.jpg',
      'role': 'member',
      'side': 'customer',
      'joinedAt': t0.toIso8601String(),
    });
    expect(c.role, ChatMemberRole.member);
    expect(c.side, ChatMemberSide.customer);
    expect(c.avatarUrl, 'https://cdn.test/a.jpg');
    expect(c.isFormer, isFalse);
    expect(
      () => chatMemberFromJson({'userId': 'u3'}),
      throwsA(isA<ApiException>()),
    );
  });

  test('group system kinds are kept as payload kinds', () {
    for (final kind in [
      'group_created',
      'member_joined',
      'member_left',
      'member_removed',
      'group_renamed',
      'group_closed',
    ]) {
      final m = chatMessageFromJson({
        'id': 'm',
        'senderId': null,
        'type': 'system',
        'system': {'kind': kind, 'name': 'Lan', 'userId': 'u1'},
        'createdAt': t0.toIso8601String(),
      });
      expect(m.system!.kind, kind);
      expect(m.system!.name, 'Lan');
      expect(m.system!.userId, 'u1');
      expect(m.system!.isGroupEvent, isTrue, reason: kind);
    }
    expect(const SystemPayload(kind: 'booking_status').isGroupEvent, isFalse);
  });

  test('contact_leak maps to ChatErrorCode.contactLeak', () {
    expect(chatErrorCodeOf('contact_leak'), ChatErrorCode.contactLeak);
  });

  test('ChatMessage: text, image with url, location, system', () {
    final text = chatMessageFromJson({
      'id': 'm1',
      'chatId': 'c1_p1',
      'senderId': 'c1',
      'type': 'text',
      'body': 'hi',
      'image': null,
      'point': null,
      'system': null,
      'createdAt': t0.toIso8601String(),
    });
    expect(text.type, MessageType.text);
    expect(text.body, 'hi');
    expect(text.createdAt, t0);
    expect(text.createdAt.isUtc, isTrue);
    expect(text.sendState, MessageSendState.sent);

    final image = chatMessageFromJson({
      'id': 'm2',
      'chatId': 'c1_p1',
      'senderId': 'c1',
      'type': 'image',
      'body': null,
      'image': {'fileId': 'f1', 'url': 'https://cdn.test/f1.jpg'},
      'point': null,
      'system': null,
      'createdAt': t0.toIso8601String(),
    });
    expect(image.type, MessageType.image);
    expect(image.imagePath, 'f1');
    expect(image.imageUrl, 'https://cdn.test/f1.jpg');

    final hidden = chatMessageFromJson({
      'id': 'm2',
      'chatId': 'c1_p1',
      'senderId': 'c1',
      'type': 'image',
      'body': null,
      'image': {'fileId': 'f1', 'url': null},
      'point': null,
      'system': null,
      'createdAt': t0.toIso8601String(),
    });
    expect(hidden.imageUrl, isNull);
    expect(hidden.imagePath, 'f1');

    final loc = chatMessageFromJson({
      'id': 'm3',
      'chatId': 'c1_p1',
      'senderId': 'c1',
      'type': 'location',
      'body': null,
      'image': null,
      'point': {'lat': 10.5, 'lng': 106.25},
      'system': null,
      'createdAt': t0.toIso8601String(),
    });
    expect(loc.point, (lat: 10.5, lng: 106.25));

    final sys = chatMessageFromJson({
      'id': 'm4',
      'chatId': 'c1_p1',
      'senderId': null,
      'type': 'system',
      'body': null,
      'image': null,
      'point': null,
      'system': {
        'kind': 'reschedule_proposal',
        'proposal': {
          'day': '2026-12-01',
          'start': '09:00',
          'end': '11:00',
          'byRole': 'photographer',
        },
        'answer': 'accepted',
        'answeredBy': 'c1',
        'answeredAt': t1.toIso8601String(),
      },
      'createdAt': t0.toIso8601String(),
    });
    expect(sys.senderId, isNull);
    expect(sys.type, MessageType.system);
    expect(sys.system!.kind, 'reschedule_proposal');
    expect(sys.system!.proposal!.byRole, 'photographer');
    expect(sys.system!.answeredAt, t1);
  });

  test('ChatListItem carries the unread count', () {
    final item = chatListItemFromJson({'chat': serverChat(), 'unreadCount': 3});
    expect(item.unreadCount, 3);
    expect(item.thread.id, 'c1_p1');
  });

  test('a malformed body is an ApiException(malformed)', () {
    expect(
      () => chatThreadFromJson({'id': 'x'}),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          ApiException.malformed,
        ),
      ),
    );
    expect(() => chatMessageFromJson('nope'), throwsA(isA<ApiException>()));
  });

  test('every ApiException code maps like the callable codes', () {
    const table = {
      'limit_exceeded': ChatErrorCode.limitExceeded,
      'not_eligible': ChatErrorCode.notEligible,
      'permission_denied': ChatErrorCode.permissionDenied,
      'unauthenticated': ChatErrorCode.permissionDenied,
      'not_found': ChatErrorCode.notFound,
      'conflict': ChatErrorCode.conflict,
      'day_taken': ChatErrorCode.dayTaken,
      'invalid_argument': ChatErrorCode.invalidArgument,
      'blocked': ChatErrorCode.blocked,
      'network': ChatErrorCode.network,
      'internal': ChatErrorCode.unknown,
      'malformed': ChatErrorCode.unknown,
    };
    for (final MapEntry(:key, :value) in table.entries) {
      expect(chatErrorCodeOf(key), value, reason: key);
    }
  });
}
