// test/data/contracts/spot_schedule_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_repository.dart';

import 'booking_contract_world.dart';

class SpotScheduleHarness {
  const SpotScheduleHarness({required this.as});

  /// The repository acting as [uid]: call it again for each call.
  final SpotRepository Function(String uid) as;
}

/// The world photographer opens (the server takes days up to 60 ahead) a schedule at the organizer's spot on two
/// future days, offers slots on it, then cancels everything: the world is left
/// as it was.
void spotScheduleContract(
  String label,
  Future<SpotScheduleHarness> Function() create,
) {
  group('$label SpotRepository schedule contract', () {
    final w = BookingContractWorld.load();

    List<String> days() {
      final base = vnToday(DateTime.now().toUtc()).add(
        Duration(days: 5 + DateTime.now().microsecondsSinceEpoch ~/ 1000 % 50),
      );
      return [
        dayKeyOf(base),
        dayKeyOf(base.add(const Duration(days: 1))),
      ];
    }

    test('saveSchedule returns addedDays and the schedule shows at the spot', () async {
      final h = await create();
      // A day another run or booking holds is a day_conflict: try other days.
      late List<String> chosen;
      late ({String scheduleId, List<String> addedDays}) saved;
      for (var i = 0; ; i++) {
        chosen = days();
        try {
          saved = await h.as(w.photographer).saveSchedule(
            SpotScheduleInput(
              spotId: w.spotId,
              days: chosen,
              window: const SpotWindow(start: '06:00', end: '09:00'),
              serviceIds: [w.service.id],
            ),
          );
          break;
        } on SpotError catch (e) {
          if (e.code != SpotErrorCode.dayConflict || i >= 20) rethrow;
        }
      }
      expect(saved.addedDays, chosen);

      final open = await h.as(w.customer).openSchedulesAt(w.spotId);
      final s = open.firstWhere((s) => s.id == saved.scheduleId);
      expect(s.providerId, w.photographer);
      expect(s.days, chosen);
      expect(s.window, const SpotWindow(start: '06:00', end: '09:00'));
      expect(s.open, isTrue);
      expect(
        (await h.as(w.photographer).schedule(saved.scheduleId))?.serviceIds,
        [w.service.id],
      );
      final mine = await h.as(w.photographer).watchMine(w.photographer).first;
      expect(mine.map((s) => s.id), contains(saved.scheduleId));
      final day = await h.as(w.customer).spotDay(saved.scheduleId, chosen.first);
      expect(day?.taken ?? const <SpotInterval>[], isEmpty);

      final offerId = await h.as(w.photographer).saveOffer(
        SlotOfferInput(
          scheduleId: saved.scheduleId,
          name: 'Gói 30 phút',
          price: 400000,
          slotMinutes: 30,
          gapMinutes: 10,
          photoCount: 20,
          editedCount: 5,
          deliveryDays: 3,
        ),
      );
      final offers = await h.as(w.customer).openOffersAt(w.spotId);
      expect(offers.firstWhere((o) => o.id == offerId).price, 400000);
      expect(
        (await h.as(w.photographer).watchMyOffers(w.photographer).first).map((o) => o.id),
        contains(offerId),
      );
      await h.as(w.photographer).closeOffer(offerId);
      expect(
        (await h.as(w.customer).openOffersAt(w.spotId)).map((o) => o.id),
        isNot(contains(offerId)),
      );

      await h.as(w.photographer).cancelSchedule(saved.scheduleId);
      expect(
        (await h.as(w.customer).openSchedulesAt(w.spotId)).map((s) => s.id),
        isNot(contains(saved.scheduleId)),
      );
    });

    test('the entry event of the spot is on sale and its residents are listed', () async {
      final h = await create();
      final e = await h.as(w.customer).watchEntryEvent(w.spotId).first;
      expect(e?.id, w.entry['eventId']);
      expect(e?.ticketTypes.map((t) => t.id), ['adult', 'child']);
      expect(await h.as(w.customer).watchResidents(w.spotId).first, isEmpty);
    });
  });
}
