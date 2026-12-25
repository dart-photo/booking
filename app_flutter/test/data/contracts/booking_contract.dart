// test/data/contracts/booking_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';

import 'booking_contract_world.dart';

/// [as] gives the repository acting as one user. A change one user makes
/// shows for another through it (the HTTP stack and the Fake's viewer model).
class BookingHarness {
  const BookingHarness({required this.as});
  final BookingRepository Function(String uid) as;
}

/// Polls [read] until [done] holds (the realtime push and the refetch take a
/// moment on the HTTP stack).
Future<T> eventually<T>(
  T Function() read,
  bool Function(T) done, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final end = DateTime.now().add(timeout);
  while (true) {
    final v = read();
    if (done(v)) return v;
    if (DateTime.now().isAfter(end)) {
      fail('condition not reached within $timeout; last value: $v');
    }
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}

/// A weekday far enough ahead to be free and bookable, different on most runs
/// (a weekend would carry the world's weekend price rule). The world's own
/// booking days lie in the past once its authoring month is over, so cases
/// that need a bookable day book a new one.
String bookableDay() {
  var d = vnToday(DateTime.now().toUtc()).add(
    Duration(days: 30 + DateTime.now().microsecondsSinceEpoch ~/ 1000 % 150),
  );
  while (d.weekday > DateTime.friday) {
    d = d.add(const Duration(days: 1));
  }
  return dayKeyOf(d);
}

/// The studio's package of the contract world (`seedContractWorld` names it
/// `<studio>_service`).
String studioServiceId(BookingContractWorld w) => '${w.studio}_service';

/// A paid, accepted booking of the world's studio on a future day: the
/// customer books and pays (fake transfer), the studio accepts.
Future<String> acceptedStudioBooking(
  BookingHarness h,
  BookingContractWorld w,
) async {
  final customer = h.as(w.customer);
  // Earlier runs leave bookings behind: try another day when one is taken.
  Booking? draft;
  for (var i = 0; draft == null; i++) {
    try {
      draft = await customer.createBooking(
        photographerId: w.studio,
        serviceId: studioServiceId(w),
        day: bookableDay(),
        start: '09:00',
        place: const BookingPlace(name: 'Hồ Gươm'),
      );
    } on BookingException catch (e) {
      if (e.code != 'day_taken' || i >= 20) rethrow;
    }
  }
  final checkout = await customer.createPayment(
    bookingId: draft.id,
    method: PayMethod.bankQr,
  );
  await customer.confirmFakePayment(paymentId: checkout.paymentId);
  await h
      .as(w.studio)
      .transitionBooking(bookingId: draft.id, action: 'accept');
  return draft.id;
}

/// Run against a world that has just been seeded: a case moves
/// `ctr_b_requested` along; others add bookings, so seed again before another
/// run. The customer needs a phone to book (the HTTP harness saves one).
void bookingRepositoryContract(
  String label,
  Future<BookingHarness> Function() create,
) {
  group('$label BookingRepository contract', () {
    final w = BookingContractWorld.load();

    test(
      'createBooking returns a draft with addons priced by the server',
      () async {
        final repo = (await create()).as(w.customer);
        final picks = [
          const AddonPick('ctr_addon_makeup', 2),
          const AddonPick('ctr_addon_retouch', 3),
        ];
        final lines = [for (final p in picks) w.addon(p.addonId)];
        final int total =
            w.service.price +
            [
              for (var i = 0; i < picks.length; i++)
                (lines[i]['price'] as int) * picks[i].qty,
            ].fold<int>(0, (a, b) => a + b);

        final b = await repo.createBooking(
          photographerId: w.photographer,
          serviceId: w.service.id,
          day: bookableDay(),
          start: '09:00',
          place: const BookingPlace(name: 'Hồ Gươm'),
          addons: picks,
          expectedTotal: total,
        );

        expect(b.status, BookingStatus.draft);
        expect(b.customerId, w.customer);
        expect(b.photographerId, w.photographer);
        expect(b.serviceId, w.service.id);
        expect(b.serviceSnapshot.price, w.service.price);
        expect(b.addons.length, picks.length);
        for (var i = 0; i < picks.length; i++) {
          final l = b.addons.firstWhere((l) => l.addonId == picks[i].addonId);
          expect(l.name, lines[i]['name']);
          expect(l.unitPrice, lines[i]['price']);
          expect(l.qty, picks[i].qty);
          expect(l.amount, (lines[i]['price'] as int) * picks[i].qty);
        }
        expect(b.totalVnd, total);

        final again = await repo.getBooking(b.id);
        expect(again?.id, b.id);
        expect(again?.status, BookingStatus.draft);
      },
    );

    test(
      'transition with a wrong actor throws BookingException(permission_denied)',
      () async {
        final repo = (await create()).as(w.customer);
        await expectLater(
          repo.transitionBooking(
            bookingId: w.requestedBooking,
            action: 'accept',
          ),
          throwsA(
            isA<BookingException>().having(
              (e) => bookingErrorOf(e),
              'code',
              BookingErrorCode.permissionDenied,
            ),
          ),
        );
      },
    );

    test('watchCustomerBookings emits again after a transition', () async {
      final h = await create();
      final seen = <List<Booking>>[];
      final sub = h
          .as(w.customer)
          .watchCustomerBookings(w.customer)
          .listen(seen.add);
      addTearDown(sub.cancel);
      BookingStatus? statusOf(List<List<Booking>> all) => all.isEmpty
          ? null
          : all.last
                .where((b) => b.id == w.requestedBooking)
                .map((b) => b.status)
                .firstOrNull;

      await eventually(() => seen.toList(), (all) => all.isNotEmpty);
      expect(statusOf(seen), BookingStatus.requested);
      expect(
        seen.last.every((b) => b.status != BookingStatus.draft),
        isTrue,
        reason: 'drafts are not listed',
      );
      // Let the realtime stream connect before the change.
      await Future<void>.delayed(const Duration(seconds: 1));

      await h
          .as(w.photographer)
          .transitionBooking(bookingId: w.requestedBooking, action: 'accept');

      final after = await eventually(
        () => statusOf(seen),
        (s) => s != BookingStatus.requested,
      );
      expect({
        BookingStatus.accepted,
        BookingStatus.upcoming,
      }, contains(after));
    });

    test(
      'the photographer lists the booking; the booking reads back with its add-ons',
      () async {
        final h = await create();
        final provider = await h
            .as(w.photographer)
            .watchPhotographerBookings(w.photographer)
            .first;
        expect(provider.map((b) => b.id), contains(w.requestedBooking));
        expect(provider.every((b) => b.photographerId == w.photographer), true);

        final b = await h.as(w.customer).getBooking(w.addonsBooking);
        expect(b!.addons.map((l) => l.addonId), [
          'ctr_addon_car',
          'ctr_addon_retouch',
        ]);
        expect(await h.as(w.customer).getBooking('ctr_no_such'), isNull);
        expect(await h.as(w.otherCustomer).getBooking(w.addonsBooking), isNull);
      },
    );

    test('a studio booking handed to a member is listed for that member', () async {
      final h = await create();
      final id = await acceptedStudioBooking(h, w);
      await h.as(w.studio).assign(id, w.member);
      final assigned = await h
          .as(w.member)
          .watchAssignedBookings(w.member)
          .first;
      final b = assigned.firstWhere((b) => b.id == id);
      expect(b.studio?.assigneeId, w.member);
      expect(b.photographerId, w.studio, reason: 'the studio stays the provider');
      expect(
        (await h.as(w.studio).watchPhotographerBookings(w.studio).first).map(
          (b) => b.id,
        ),
        contains(id),
      );
    });

    test('watchBookingContact reads for the parties, not for a stranger', () async {
      final h = await create();
      final mine = await h
          .as(w.customer)
          .watchBookingContact(w.addonsBooking)
          .first;
      expect(mine?.name, w.contact['name']);
      expect(mine?.phone, w.contact['phone']);
      final theirs = await h
          .as(w.photographer)
          .watchBookingContact(w.addonsBooking)
          .first;
      expect(theirs?.name, w.contact['name']);
      expect(
        await h
            .as(w.otherCustomer)
            .watchBookingContact(w.addonsBooking)
            .first,
        isNull,
      );
    });

    test('watchEvents and watchMilestones read a booking timeline', () async {
      final h = await create();
      final events = await h
          .as(w.customer)
          .watchEvents('ctr_b_completed_recent')
          .first;
      expect(events.map((e) => e.status), contains(BookingStatus.completed));
      expect(events.every((e) => e.bookingId == 'ctr_b_completed_recent'), true);
      final ms = await h
          .as(w.customer)
          .watchMilestones('ctr_b_completed_recent')
          .first;
      expect(ms == null || ms.shootAmount + ms.deliveryAmount > 0, isTrue);
    });

    test('watchBookingContact is null for a pending collaborator', () async {
      final h = await create();
      final id = await acceptedStudioBooking(h, w);
      await h
          .as(w.studio)
          .assign(id, w.collaborator, collaborator: true, agreedFee: 600000);
      final collab = h.as(w.collaborator);
      expect(await collab.watchBookingContact(id).first, isNull);
      expect(await collab.getBooking(id), isNull);
      // the offer is not listed with the collaborator's bookings either
      final listed = await collab.watchAssignedBookings(w.collaborator).first;
      expect(listed.map((b) => b.id), isNot(contains(id)));
    });
  });
}
