// test/data/contracts/collab_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/collab/collab_repository.dart';

import 'booking_contract_world.dart';

class CollabHarness {
  const CollabHarness({required this.as, required this.pendingOffer});

  /// The repository acting as [uid]: call it again for each call.
  final CollabRepository Function(String uid) as;

  /// A studio booking offered to the world's collaborator, still pending:
  /// returns its booking id (the HTTP stack books, pays, accepts and hands it
  /// over; the Fake seeds the job).
  final Future<String> Function() pendingOffer;
}

/// The studio `ctr_studio` and its active collaborator `ctr_collab` (Dũng,
/// default fee 600 000). The offer cases hand a new studio booking to Dũng:
/// seed the world again before another run.
void collabRepositoryContract(
  String label,
  Future<CollabHarness> Function() create,
) {
  group('$label CollabRepository contract', () {
    final w = BookingContractWorld.load();

    test('the studio and the collaborator both list their active collaboration', () async {
      final h = await create();
      final studio = await h.as(w.studio).watchAsStudio(w.studio).first;
      final c = studio.firstWhere((c) => c.collaboratorId == w.collaborator);
      expect(c.status, CollabStatus.active);
      expect(c.defaultFee, w.collaborationFee);
      expect(c.collaboratorName, 'Dũng');
      final mine = await h
          .as(w.collaborator)
          .watchAsCollaborator(w.collaborator)
          .first;
      expect(mine.map((c) => c.studioId), contains(w.studio));
      final pairs = await h.as(w.studio).pairsOf(w.studio, [w.collaborator, 'nobody']);
      expect(pairs.map((c) => c.collaboratorId), [w.collaborator]);
    });

    test('respondOffer accept returns OfferStatus.accepted and both sides see the job', () async {
      final h = await create();
      final id = await h.pendingOffer();
      final pending = await h
          .as(w.collaborator)
          .watchJobsAsCollaborator(w.collaborator)
          .first;
      expect(pending.firstWhere((j) => j.bookingId == id).offerStatus, OfferStatus.pending);

      final status = await h.as(w.collaborator).respondOffer(id, accept: true);
      expect(status, OfferStatus.accepted);
      final mine = await h
          .as(w.collaborator)
          .watchJobsAsCollaborator(w.collaborator)
          .first;
      final job = mine.firstWhere((j) => j.bookingId == id);
      expect(job.offerStatus, OfferStatus.accepted);
      expect(job.agreedFee, 600000);
      final studio = await h.as(w.studio).watchJobsAsStudio(w.studio).first;
      expect(
        studio.firstWhere((j) => j.bookingId == id).offerStatus,
        OfferStatus.accepted,
      );
    });

    test('openChat answers the collab chat id', () async {
      final h = await create();
      expect(
        await h.as(w.studio).openChat(collaboratorId: w.collaborator),
        'collab_${w.studio}_${w.collaborator}',
      );
      expect(
        await h.as(w.collaborator).openChat(studioId: w.studio),
        'collab_${w.studio}_${w.collaborator}',
      );
    });

    test('setDefaultFee changes the suggested fee and null clears it', () async {
      final h = await create();
      await h.as(w.studio).setDefaultFee(w.collaborator, 700000);
      var l = await h.as(w.studio).watchAsStudio(w.studio).first;
      expect(l.firstWhere((c) => c.collaboratorId == w.collaborator).defaultFee, 700000);
      await h.as(w.studio).setDefaultFee(w.collaborator, w.collaborationFee);
      l = await h.as(w.studio).watchAsStudio(w.studio).first;
      expect(
        l.firstWhere((c) => c.collaboratorId == w.collaborator).defaultFee,
        w.collaborationFee,
      );
    });
  });
}
