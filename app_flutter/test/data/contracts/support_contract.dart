// test/data/contracts/support_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/support/support_repository.dart';
import 'package:photobooking/data/support/support_thread.dart';

import 'contract_world.dart';

/// [as] gives the repository acting as one user; [freshUid] is a user with no
/// help thread yet (the HTTP stack makes a new one, the Fake has one user).
class SupportHarness {
  const SupportHarness({required this.as, required this.freshUid});
  final SupportRepository Function(String uid) as;
  final String Function() freshUid;
}

/// Each run sends new messages as a new user, so the world needs no re-seed.
void supportRepositoryContract(
  String name,
  Future<SupportHarness> Function(DeliveryWorld world) make,
) {
  group('$name SupportRepository contract', () {
    final world = DeliveryWorld.load();

    test('send creates the help thread; messages come back oldest first', () async {
      final h = await make(world);
      final uid = h.freshUid();
      final repo = h.as(uid);
      expect(repo.helpThreadIdFor(uid), 'help_$uid');
      expect(await repo.watchThread(repo.helpThreadIdFor(uid)).first, isNull);

      final threadId = await repo.send(
        text: 'Mình cần hỗ trợ về buổi chụp.',
        clientId: newUlid(),
      );
      expect(threadId, repo.helpThreadIdFor(uid));
      await repo.send(
        threadId: threadId,
        text: 'Mình bổ sung thêm một câu hỏi.',
        clientId: newUlid(),
      );

      final thread = await repo.watchThread(threadId).first;
      expect(thread, isNotNull);
      expect(thread!.id, threadId);
      expect(thread.kind, SupportThreadKind.help);
      expect(thread.status, 'open');

      final messages = await repo.watchMessages(threadId).first;
      expect([for (final m in messages) m.body], [
        'Mình cần hỗ trợ về buổi chụp.',
        'Mình bổ sung thêm một câu hỏi.',
      ]);
      expect([for (final m in messages) m.senderId], [uid, uid]);
    });

    test('the seeded help thread reads back oldest first', () async {
      final h = await make(world);
      final repo = h.as(world.helpOwner);
      final id = repo.helpThreadIdFor(world.helpOwner);

      final thread = await repo.watchThread(id).first;
      expect(thread, isNotNull);
      expect(thread!.kind, SupportThreadKind.help);

      final messages = await repo.watchMessages(id).first;
      expect(
        [for (final m in messages) m.body],
        [for (final m in world.helpMessages) m.body],
      );
      expect(messages.first.senderId, world.helpOwner);
      expect(messages.first.senderRole, isNot(SupportSenderRole.staff));
      expect(messages.last.senderRole, SupportSenderRole.staff);
    });
  });
}
