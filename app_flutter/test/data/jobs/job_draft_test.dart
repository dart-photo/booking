// test/data/jobs/job_draft_test.dart
//
// #430: S15.01 prefilled from a booking nobody accepted (S05.02 "Đăng việc mở").
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/job_draft.dart';

import '../../support/booking_fixtures.dart';

void main() {
  // Vietnamese calendar day 2026-10-10.
  final today = DateTime.utc(2026, 10, 10);

  group('JobDraft.fromBooking', () {
    test('fills schedule, area, budget max and description; title empty', () {
      final b = makeTestBooking(
        id: 'b1',
        day: '2026-10-20',
        start: '09:00',
        end: '11:00',
        status: BookingStatus.expired,
      );

      final d = JobDraft.fromBooking(b, draftId: 'd1', today: today);

      expect(d.draftId, 'd1');
      expect(d.title, isEmpty);
      expect(d.specialtyId, isEmpty);
      expect(d.description, 'Chụp ảnh kỷ niệm');
      expect(d.schedule.kind, ScheduleKind.fixed);
      expect(d.schedule.day, '2026-10-20');
      expect(d.schedule.start, '09:00');
      expect(d.schedule.end, '11:00');
      expect(d.schedule.durationMinutes, 120);
      expect(d.area.name, 'Hồ Hoàn Kiếm, Hà Nội');
      expect(d.area.lat, 21.0285);
      expect(d.area.lng, 105.8542);
      expect(d.budget?.max, 1000000);
      // The server needs 0 < min <= max: the price already agreed is both.
      expect(d.budget?.min, 1000000);
      // Far enough away: the default quote window stays.
      expect(d.deadlineDays, 3);
    });

    test('a specialty passed in is kept', () {
      final d = JobDraft.fromBooking(
        makeTestBooking(),
        draftId: 'd1',
        today: today,
        specialtyId: 'portrait',
      );
      expect(d.specialtyId, 'portrait');
    });

    test('a booking 2 days away gets a deadline the server accepts', () {
      final d = JobDraft.fromBooking(
        makeTestBooking(day: '2026-10-12'),
        draftId: 'd1',
        today: today,
      );
      // The shoot day must come after the quote deadline day.
      expect(d.schedule.kind, ScheduleKind.fixed);
      expect(d.schedule.day, '2026-10-12');
      expect(d.deadlineDays, 1);
    });

    test('a booking 4 days away shortens the window to 3', () {
      final d = JobDraft.fromBooking(
        makeTestBooking(day: '2026-10-14'),
        draftId: 'd1',
        today: today,
      );
      expect(d.deadlineDays, 3);
      final d2 = JobDraft.fromBooking(
        makeTestBooking(day: '2026-10-13'),
        draftId: 'd1',
        today: today,
      );
      expect(d2.deadlineDays, 2);
    });

    test('a booking tomorrow switches to a flexible window from the day '
        'after tomorrow', () {
      final d = JobDraft.fromBooking(
        makeTestBooking(day: '2026-10-11'),
        draftId: 'd1',
        today: today,
      );
      expect(d.schedule.kind, ScheduleKind.flexible);
      expect(d.schedule.from, '2026-10-12');
      expect(d.schedule.to, isNotNull);
      expect(d.deadlineDays, 1);
    });

    test('a place without coordinates leaves the area for the customer', () {
      final d = JobDraft.fromBooking(
        makeTestBooking(place: const BookingPlace(name: 'Bến Bạch Đằng')),
        draftId: 'd1',
        today: today,
      );
      // No coordinates: the area picker stays empty (S15.01 asks again).
      expect(d.area.name, isEmpty);
    });
  });
}
