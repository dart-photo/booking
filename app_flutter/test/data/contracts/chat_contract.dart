// test/data/contracts/chat_contract.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/chat/chat_repository.dart';

import 'contract_world.dart';

typedef WorldChatText = ({String from, String body, int agoMinutes});

class WorldChat {
  WorldChat(Map<String, dynamic> j)
    : kind = j['kind'] as String,
      customerId = j['customerId'] as String,
      photographerId = j['photographerId'] as String,
      bookingId = j['bookingId'] as String?,
      texts = [
        for (final t in (j['texts'] as List).cast<Map<String, dynamic>>())
          (
            from: t['from'] as String,
            body: t['body'] as String,
            agoMinutes: t['agoMinutes'] as int,
          ),
      ],
      unread = {
        for (final e in (j['unread'] as Map<String, dynamic>).entries)
          e.key: e.value as int,
      };

  final String kind;
  final String customerId;
  final String photographerId;
  final String? bookingId;
  final List<WorldChatText> texts;
  final Map<String, int> unread;

  String get id => '${customerId}_$photographerId';
  String messageId(int n) => 'ctr-msg-$id-$n';
  bool has(String uid) => uid == customerId || uid == photographerId;
}

/// The `chats` block of the contract world (#58), seeded in booking-be by
/// `seedContractWorld`.
class ChatWorld {
  ChatWorld._(this.chats);

  static ChatWorld load() {
    final j = jsonDecode(
      File(contractWorldPath).readAsStringSync(),
    ) as Map<String, dynamic>;
    return ChatWorld._([
      for (final c in (j['chats'] as List).cast<Map<String, dynamic>>())
        WorldChat(c),
    ]);
  }

  final List<WorldChat> chats;

  WorldChat get booking => chats.firstWhere((c) => c.kind == 'booking');
  List<WorldChat> of(String uid) => [
    for (final c in chats)
      if (c.has(uid)) c,
  ];
}

/// [as] gives the repository acting as one user. [multiUser] is whether one
/// user's writes are visible to another through it and membership is enforced
/// (the HTTP stack); the Fake models a single viewer.
class ChatHarness {
  const ChatHarness({required this.as, this.multiUser = false});
  final ChatRepository Function(String uid) as;
  final bool multiUser;
}

/// Run against a world that has just been seeded: the last case marks the
/// customer's booking chat read, so seed again before another run.
void chatRepositoryContract(
  String label,
  Future<ChatHarness> Function() create,
) {
  group('$label ChatRepository contract', () {
    final world = ChatWorld.load();
    final customer = world.booking.customerId;
    final photographer = world.booking.photographerId;

    test(
      'lists the viewer chats, newest first, with their unread counts',
      () async {
        final h = await create();
        final items = await h.as(customer).watchMyChats().first;
        final mine = world.of(customer);
        expect(items.map((i) => i.thread.id).toSet(), {
          for (final c in mine) c.id,
        });
        // The booking chat has the newest message.
        expect(items.first.thread.id, world.booking.id);
        for (final c in mine) {
          final item = items.firstWhere((i) => i.thread.id == c.id);
          expect(item.unreadCount, c.unread[customer] ?? 0, reason: c.id);
          expect(item.thread.kind.name, c.kind, reason: c.id);
          expect(item.thread.bookingId, c.bookingId, reason: c.id);
        }
      },
    );

    test('a chat reads back with its messages, oldest first', () async {
      final h = await create();
      final repo = h.as(customer);
      final thread = await repo.watchThread(world.booking.id).first;
      expect(thread!.customerId, customer);
      expect(thread.photographerId, photographer);

      final messages = await repo.watchMessages(world.booking.id).first;
      final texts = world.booking.texts;
      expect(
        [for (final m in messages.take(texts.length)) m.body],
        [for (final t in texts) t.body],
      );
      expect(
        [for (final m in messages.take(texts.length)) m.senderId],
        [for (final t in texts) t.from],
      );
      expect(messages.first.id, world.booking.messageId(1));
      expect(messages.first.type, MessageType.text);
    });

    test('openInquiry twice returns one chat id', () async {
      final h = await create();
      final repo = h.as(customer);
      final other = world.chats.firstWhere(
        (c) => c.kind == 'inquiry' && c.customerId == customer,
      );
      final a = await repo.openInquiry(other.photographerId);
      final b = await repo.openInquiry(other.photographerId);
      expect(a, other.id);
      expect(b, a);
    });

    test('a text sent by the customer appears for the photographer, unread +1, markRead makes it 0', () async {
      final h = await create();
      if (!h.multiUser) return;
      final chatId = world.booking.id;
      Future<int> unreadOf(String uid) async {
        final items = await h.as(uid).watchMyChats().first;
        return items.firstWhere((i) => i.thread.id == chatId).unreadCount;
      }

      final before = await unreadOf(photographer);
      final clientId = 'ctr_${DateTime.now().microsecondsSinceEpoch}';
      await h
          .as(customer)
          .sendText(chatId, 'Xin chào từ hợp đồng', clientId: clientId);

      expect(await unreadOf(photographer), before + 1);
      final messages = await h.as(photographer).watchMessages(chatId).first;
      expect(messages.last.id, clientId);
      expect(messages.last.body, 'Xin chào từ hợp đồng');

      await h.as(photographer).markRead(chatId);
      expect(await unreadOf(photographer), 0);
    });

    test('a stranger cannot read a chat', () async {
      final h = await create();
      if (!h.multiUser) return;
      final stranger = h.as(
        'ctr_stranger_${DateTime.now().microsecondsSinceEpoch}',
      );
      expect(await stranger.watchThread(world.booking.id).first, isNull);
      await expectLater(
        stranger.watchMessages(world.booking.id).first,
        throwsA(
          isA<ChatException>().having(
            (e) => e.code,
            'code',
            ChatErrorCode.permissionDenied,
          ),
        ),
      );
    });

    test('markRead zeroes the viewer unread of the booking chat', () async {
      final h = await create();
      final repo = h.as(customer);
      await repo.markRead(world.booking.id);
      final items = await repo.watchMyChats().first;
      expect(
        items.firstWhere((i) => i.thread.id == world.booking.id).unreadCount,
        0,
      );
    });
  });
}
