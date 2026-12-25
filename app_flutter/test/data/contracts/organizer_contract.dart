// test/data/contracts/organizer_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/organizer/organizer_repository.dart';

import 'booking_contract_world.dart';

class OrganizerHarness {
  const OrganizerHarness({required this.as});

  /// The repository acting as [uid]: call it again for each call.
  final OrganizerRepository Function(String uid) as;
}

/// The organizer `ctr_organizer` (Bãi đá sông Hồng, one managed spot, an entry
/// event). Uploads (avatar, claim proofs) need the real file store: they are
/// covered by the adapter tests over mock_api.
void organizerRepositoryContract(
  String label,
  Future<OrganizerHarness> Function() create,
) {
  group('$label OrganizerRepository contract', () {
    final w = BookingContractWorld.load();
    final entry = w.entry;

    test('watchMine shows the organizer and watch shows the public profile', () async {
      final h = await create();
      final mine = await h.as(w.organizer).watchMine().first;
      expect(mine?.id, w.organizer);
      expect(mine?.status, OrganizerStatus.active);
      expect(mine?.managedSpotIds, contains(w.spotId));
      final pub = await h.as(w.customer).watch(w.organizer).first;
      expect(pub?.name, mine?.name);
      expect(await h.as(w.customer).watchMine().first, isNull);
    });

    test('watchEntryDay has nothing sold before the first sale', () async {
      final h = await create();
      final day = await h
          .as(w.organizer)
          .watchEntryDay(entry['eventId'] as String, '2030-01-01')
          .first;
      // the server answers a day without sales as zeros, the Fake as nothing
      expect(day?.sold ?? 0, 0);
      expect(day?.closed ?? false, isFalse);
    });

    test('closeEntryDay returns refunded and left', () async {
      final h = await create();
      // A week after the visit day of the seeded ticket: nothing sold, so
      // nothing to refund.
      final day = dayKeyOf(
        parseDayKey(entry['visitDay'] as String)!.add(const Duration(days: 7)),
      );
      final r = await h
          .as(w.organizer)
          .closeEntryDay(entry['eventId'] as String, day);
      expect(r.refunded, 0);
      expect(r.left, 0);
    });

    test('watchMyClaims and watchGateStaff start empty', () async {
      final h = await create();
      expect(await h.as(w.organizer).watchMyClaims().first, isEmpty);
      expect(await h.as(w.organizer).watchGateStaff().first, isEmpty);
      expect(await h.as(w.collaborator).watchMyGateInvites().first, isEmpty);
    });
  });
}
