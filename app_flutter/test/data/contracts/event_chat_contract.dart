// test/data/contracts/event_chat_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/chat/chat.dart';
import 'package:photobooking/data/events/event_chat_repository.dart';

import 'contract_world.dart';

/// [as] gives the group chat acting as one user.
class EventChatHarness {
  const EventChatHarness({required this.as});
  final EventChatRepository Function(String uid) as;
}

/// Reads the seeded free event's chat (the host moderates, the customer holds
/// a paid free ticket and so is a member, the other customer has none). Each
/// case only adds a message or a pin, so a run needs no new seed.
void eventChatRepositoryContract(
  String name,
  Future<EventChatHarness> Function(EventWorld world) make,
) {
  group('$name EventChatRepository contract', () {
    final world = EventWorld.load();

    test('a paid registrant sends a text and a neighbour sees it oldest last', () async {
      final h = await make(world);
      final eventId = world.open.id;
      final text = 'Mình đến sớm 10 phút ${newUlid()}';

      await h.as(world.customer).sendText(eventId, text, clientId: newUlid());

      final seen = await h.as(world.host).watchMessages(eventId).first;
      expect(seen, isNotEmpty);
      final last = seen.last;
      expect(last.type, MessageType.text);
      expect(last.body, text);
      expect(last.senderId, world.customer);
      for (var i = 1; i < seen.length; i++) {
        expect(
          seen[i].createdAt.isBefore(seen[i - 1].createdAt),
          isFalse,
          reason: 'messages come oldest first',
        );
      }
    });

    test('a non-member watchChat is null', () async {
      final h = await make(world);
      final eventId = world.open.id;

      expect(await h.as(world.otherCustomer).watchChat(eventId).first, isNull);
      final member = await h.as(world.customer).watchChat(eventId).first;
      expect(member, isNotNull);
      expect(member!.eventId, eventId);
      expect(member.moderators, contains(world.host));
      expect(member.memberCount, greaterThanOrEqualTo(2));
    });

    test('a moderator pins an announcement and watchLatestPin shows it', () async {
      final h = await make(world);
      final eventId = world.open.id;
      final text = 'Tập trung lúc 7 giờ ${newUlid()}';

      await h.as(world.host).announce(eventId, text, clientId: newUlid());

      final pin = await h.as(world.host).watchLatestPin(eventId).first;
      expect(pin, isNotNull);
      expect(pin!.body, text);
      final seenByMember = await h
          .as(world.customer)
          .watchLatestPin(eventId)
          .first;
      expect(seenByMember?.messageId, pin.messageId);
    });
  });
}
