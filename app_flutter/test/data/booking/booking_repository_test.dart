import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';

import '../../support/booking_fixtures.dart';
import '../../support/fake_booking_repository.dart';

void main() {
  test('bookingErrorOf maps not_accepting_orders to notAcceptingOrders', () {
    expect(
      bookingErrorOf(const BookingException('not_accepting_orders')),
      BookingErrorCode.notAcceptingOrders,
    );
  });

  test('bookingErrorOf maps blocked to blocked', () {
    expect(
      bookingErrorOf(const BookingException('blocked')),
      BookingErrorCode.blocked,
    );
  });

  test('bookingErrorOf maps outside_schedule, slot_taken, spot_archived', () {
    expect(
      bookingErrorOf(const BookingException('outside_schedule')),
      BookingErrorCode.outsideSchedule,
    );
    expect(
      bookingErrorOf(const BookingException('slot_taken')),
      BookingErrorCode.slotTaken,
    );
    expect(
      bookingErrorOf(const BookingException('spot_archived')),
      BookingErrorCode.spotArchived,
    );
  });

  group('FakeBookingRepository', () {
    late FakeBookingRepository repo;

    setUp(() {
      repo = FakeBookingRepository(customerId: 'c1');
    });

    test('createBooking creates draft booking and emits on watch', () async {
      final b = await repo.createBooking(
        photographerId: 'p1',
        serviceId: 's1',
        day: '2026-10-20',
        start: '09:00',
        place: const BookingPlace(name: 'Hà Nội'),
      );

      expect(b.status, BookingStatus.draft);
      expect(b.customerId, 'c1');
      expect(b.photographerId, 'p1');

      final loaded = await repo.getBooking(b.id);
      expect(loaded, isNotNull);
      expect(loaded?.id, b.id);
    });

    test('createBooking sends spotScheduleId and slotOfferId only when given', () async {
      await repo.createBooking(
        photographerId: 'p1',
        serviceId: 's1',
        day: '2026-10-20',
        start: '09:00',
        place: const BookingPlace(name: 'Hồ Tây'),
        spotScheduleId: 'sch_1',
        slotOfferId: 'off_1',
      );
      expect(repo.createCalls.last.spotScheduleId, 'sch_1');
      expect(repo.createCalls.last.slotOfferId, 'off_1');

      await repo.createBooking(
        photographerId: 'p1',
        serviceId: 's1',
        day: '2026-10-20',
        start: '09:00',
        place: const BookingPlace(name: 'Hà Nội'),
      );
      expect(repo.createCalls.last.spotScheduleId, isNull);
      expect(repo.createCalls.last.slotOfferId, isNull);
    });

    test('deposit payment flow moves draft to requested', () async {
      final draft = await repo.createBooking(
        photographerId: 'p1',
        serviceId: 's1',
        day: '2026-10-20',
        start: '09:00',
        place: const BookingPlace(name: 'Hà Nội'),
      );

      final checkout = await repo.createPayment(
        bookingId: draft.id,
        method: PayMethod.bankQr,
      );
      expect(checkout.paymentId, 'pay_${draft.id}');
      expect((await repo.getBooking(draft.id))?.checkout?.paymentId,
          checkout.paymentId);

      final outcome = await repo.confirmFakePayment(
        paymentId: checkout.paymentId,
      );
      expect(outcome, 'paid');
      final paid = await repo.getBooking(draft.id);
      expect(paid?.status, BookingStatus.requested);
      expect(paid?.escrowStatus, EscrowStatus.held);

      final check = await repo.checkPayment(bookingId: draft.id);
      expect(check.paid, true);
    });

    test('lifecycle transitions update status', () async {
      final b = makeTestBooking(id: 'b1', status: BookingStatus.requested);
      repo.seedBooking(b);

      final accepted = await repo.transitionBooking(
        bookingId: 'b1',
        action: 'accept',
      );
      expect(accepted.status, BookingStatus.accepted);

      final completed = await repo.transitionBooking(
        bookingId: 'b1',
        action: 'complete',
      );
      expect(completed.status, BookingStatus.completed);
      expect(completed.completedAt, isNotNull);
    });

    test('watchCustomerBookings filters out drafts', () async {
      final b1 = makeTestBooking(id: 'b1', status: BookingStatus.requested);
      final b2 = makeTestBooking(id: 'b2', status: BookingStatus.draft);
      repo.seedBooking(b1);
      repo.seedBooking(b2);

      final list = await repo.watchCustomerBookings('c1').first;
      expect(list.length, 1);
      expect(list.first.id, 'b1');
    });
  });

  group('watchAssignedBookings', () {

    test('the fake emits assigned lists and errors', () async {
      final repo = FakeBookingRepository();
      final seen = <Object>[];
      final sub = repo
          .watchAssignedBookings('p1')
          .listen(
            (l) => seen.add([for (final b in l) b.id]),
            onError: (Object e) => seen.add('error'),
          );
      await Future<void>.delayed(Duration.zero);
      repo.emitAssigned([makeTestBooking(id: 'x1', photographerId: 'studio1')]);
      await Future<void>.delayed(Duration.zero);
      repo.failAssigned(StateError('permission-denied'));
      await Future<void>.delayed(Duration.zero);
      expect(seen, [
        <String>[],
        ['x1'],
        'error',
      ]);
      await sub.cancel();
    });
  });

  test('bookingErrorOf maps failed-precondition with details.field delivered/not_late to alreadyDelivered/notLate', () {
    expect(
      bookingErrorOf(const BookingException('not_eligible', field: 'delivered')),
      BookingErrorCode.alreadyDelivered,
    );
    expect(
      bookingErrorOf(const BookingException('not_eligible', field: 'not_late')),
      BookingErrorCode.notLate,
    );
    expect(
      bookingErrorOf(const BookingException('not_eligible', field: 'status')),
      BookingErrorCode.notEligible,
    );
  });

  test('BookingMilestones.fromDocs reads shoot/delivery amounts and statuses; missing docs -> null', () {
    expect(BookingMilestones.fromDocs({}), isNull);
    expect(
      BookingMilestones.fromDocs({
        'shoot': {'amount': 500000, 'status': 'released'},
      }),
      isNull,
    );
    final ms = BookingMilestones.fromDocs({
      'shoot': {'amount': 750000, 'status': 'released'},
      'delivery': {'amount': 750000, 'status': 'held'},
    });
    expect(ms, isNotNull);
    expect(ms?.shootAmount, 750000);
    expect(ms?.shootStatus, 'released');
    expect(ms?.deliveryAmount, 750000);
    expect(ms?.deliveryStatus, 'held');
  });
}
