// test/data/contracts/availability_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';

import 'booking_contract_world.dart';

class AvailabilityHarness {
  const AvailabilityHarness({required this.as});
  final AvailabilityRepository Function(String uid) as;
}

void availabilityRepositoryContract(
  String label,
  Future<AvailabilityHarness> Function() create,
) {
  group('$label AvailabilityRepository contract', () {
    final w = BookingContractWorld.load();
    final nov = DateTime.utc(2026, 11);
    final novEnd = DateTime.utc(2026, 11, 30);

    test('watchRange shows the seeded off day and the studio full day', () async {
      final h = await create();
      final days = await h
          .as(w.customer)
          .watchRange(w.photographer, from: nov, to: novEnd)
          .first;
      final off = days[parseDayKey(w.offDay['day'] as String)];
      expect(off?.state, DayState.off);
      final studio = await h
          .as(w.customer)
          .watchRange(w.studio, from: nov, to: novEnd)
          .first;
      expect(studio[parseDayKey(w.studioBookingDay)]?.state, DayState.full);
      // nothing outside the asked range
      final empty = await h
          .as(w.customer)
          .watchRange(
            w.photographer,
            from: DateTime.utc(2026, 11, 20),
            to: DateTime.utc(2026, 11, 25),
          )
          .first;
      expect(empty, isEmpty);
    });

    test('markOff then watchRange shows the off day; clearOff frees it', () async {
      final repo = (await create()).as(w.photographer);
      final day = calendarDay(
        vnToday(DateTime.now().toUtc()).add(const Duration(days: 120)),
      );
      await repo.markOff(w.photographer, [day]);
      var days = await repo
          .watchRange(w.photographer, from: day, to: day)
          .first;
      expect(days[day]?.state, DayState.off);

      await repo.clearOff(w.photographer, [day]);
      days = await repo.watchRange(w.photographer, from: day, to: day).first;
      expect(days, isEmpty);
    });
  });
}
