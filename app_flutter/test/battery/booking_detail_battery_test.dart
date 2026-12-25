// Battery guard for S05.02's customer waiting state (#430, rule #79,
// docs/testing/battery-and-performance.md): the SLA countdown is a
// CountdownText (one timer per visible unit), never a frame loop, so the
// screen is idle at rest while waiting and once the deadline has passed.
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_status.dart';

import '../support/booking_fixtures.dart';
import '../support/booking_world.dart';
import '../support/idle.dart';

Booking _waiting(Duration left) =>
    makeTestBooking(
      id: 'b1',
      status: BookingStatus.requested,
      day: '2026-10-12',
      start: '15:30',
      end: '17:30',
      escrowStatus: EscrowStatus.held,
    ).copyWith(
      acceptDeadline: worldBookingToday.add(left),
      backups: const [
        BookingBackup(photographerId: 'p2', serviceId: 's2', price: 1200000),
      ],
    );

void main() {
  testWidgets('S05.02 waiting ticks only at its deadline', (tester) async {
    await pumpBookingDetail(
      tester,
      uid: detailCustomerUid,
      bookings: RecordingBookingRepository()
        ..seedBooking(_waiting(const Duration(hours: 2))),
    );
    await expectIdle(tester);
    expect(find.text('Thợ phản hồi trong 2 giờ'), findsOneWidget);
  });

  testWidgets('S05.02 waiting is idle once the deadline has passed', (
    tester,
  ) async {
    await pumpBookingDetail(
      tester,
      uid: detailCustomerUid,
      bookings: RecordingBookingRepository()
        ..seedBooking(_waiting(-const Duration(minutes: 1))),
    );
    await expectIdle(tester);
    expect(find.textContaining('Thợ phản hồi trong'), findsNothing);
  });
}
