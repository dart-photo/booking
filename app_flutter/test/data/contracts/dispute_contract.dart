// test/data/contracts/dispute_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/disputes/dispute_repository.dart';

import 'contract_world.dart';

/// [as] gives the repository acting as one user.
class DisputeHarness {
  const DisputeHarness({required this.as});
  final DisputeRepository Function(String uid) as;
}

/// Run against a world that has just been seeded: the first case opens a
/// dispute on the approved booking, which the seed does not undo (see
/// README.md next to it).
void disputeRepositoryContract(
  String name,
  Future<DisputeHarness> Function(DeliveryWorld world) make,
) {
  group('$name DisputeRepository contract', () {
    final world = DeliveryWorld.load();

    test('open then watch shows open; the same id returns it', () async {
      final h = await make(world);
      final repo = h.as(world.customer);
      final draft = DisputeDraft(
        disputeId: newUlid(),
        subjectType: DisputeSubjectType.booking,
        subjectId: world.approved,
        reason: DisputeReason.photosMissing,
        description: 'Thợ ảnh giao thiếu ảnh so với gói đã đặt.',
      );

      expect(await repo.open(draft), draft.disputeId);

      final d = await repo.watch(draft.disputeId).first;
      expect(d, isNotNull);
      expect(d!.id, draft.disputeId);
      expect(d.status, DisputeStatus.open);
      expect(d.subjectType, DisputeSubjectType.booking);
      expect(d.subjectId, world.approved);
      expect(d.customerId, world.customer);
      expect(d.providerId, world.provider);
      expect(d.reason, DisputeReason.photosMissing);
      expect(d.description, draft.description);
      expect(d.outcome, isNull);

      // The same id again is the same dispute, not a second one.
      expect(await repo.open(draft), draft.disputeId);
      expect((await repo.watch(draft.disputeId).first)!.id, draft.disputeId);
    });

    test('a non-party watch is null', () async {
      final h = await make(world);
      final id = world.openDispute['id'] as String;

      final party = await h.as(world.customer).watch(id).first;
      expect(party, isNotNull, reason: 'the customer is a party');
      expect(party!.status, DisputeStatus.open);
      expect(party.subjectId, world.disputed);
      expect(party.reason.code, world.openDispute['reason']);

      expect(await h.as(world.otherCustomer).watch(id).first, isNull);
    });
  });
}
