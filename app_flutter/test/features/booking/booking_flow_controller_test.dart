// test/features/booking/booking_flow_controller_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/pricing/pricing_providers.dart';
import 'package:photobooking/core/payments.dart';
import 'package:photobooking/data/addons/addon_providers.dart';
import 'package:photobooking/data/booking/booking_providers.dart';
import 'package:photobooking/data/booking/booking_queue_config.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_rules.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/fake_content_repositories.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/content/service_summary.dart';
import 'package:photobooking/data/photographer/availability_providers.dart';
import 'package:photobooking/data/photographer/public_profile_providers.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/features/booking/booking_flow_controller.dart';
import 'package:photobooking/features/photographer_profile/profile_providers.dart';

import '../../support/fake_addon_repository.dart';
import '../../support/fake_booking_repository.dart';
import '../../support/fake_price_rule_repository.dart';
import '../../support/spot_booking_fixtures.dart';

void main() {
  const photographerId = 'p1';
  final today = DateTime.utc(2026, 10, 3, 10, 0);

  const package1 = ServiceSummary(
    id: 's1',
    photographerId: photographerId,
    name: 'Gói Chân Dung',
    priceVnd: 1500000,
    durationMinutes: 120,
    active: true,
  );

  const package2 = ServiceSummary(
    id: 's2',
    photographerId: photographerId,
    name: 'Gói Ngoại Cảnh',
    priceVnd: 2500000,
    durationMinutes: 240,
    active: true,
  );

  ProviderContainer makeContainer({
    List<ServiceSummary>? packages,
    UserContact? contact,
    DateTime? now,
    FakeBookingRepository? bookings,
    PhotographerPoolCache? poolCache,
    List<Override> extra = const [],
  }) {
    final effectiveNow = now ?? today;
    return ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => effectiveNow),
        calendarTodayProvider.overrideWithValue(effectiveNow),
        priceRuleRepositoryProvider.overrideWithValue(FakePriceRuleRepository()),
        profilePackagesProvider(photographerId).overrideWithValue(
          AsyncData(packages ?? [package1, package2]),
        ),
        currentContactProvider.overrideWithValue(
          AsyncData(contact ?? const UserContact(phone: '+84912345678')),
        ),
        if (bookings != null) bookingRepositoryProvider.overrideWithValue(bookings),
        photographerPoolCacheProvider.overrideWithValue(
          poolCache ?? FakePhotographerRepository(),
        ),
        addonRepositoryProvider.overrideWithValue(FakeAddonRepository()),
        ...extra,
      ],
    );
  }

  test('starts on the package step without arguments', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    final state = container.read(bookingFlowControllerProvider(args));

    expect(state.step, BookingStep.service);
    expect(state.serviceId, isNull);
    expect(state.phone, '+84912345678');
  });

  test('skips the package step when serviceId is an active package', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(
      photographerId: photographerId,
      serviceId: 's2',
    );
    final state = container.read(bookingFlowControllerProvider(args));

    expect(state.step, BookingStep.datetime);
    expect(state.serviceId, 's2');
    expect(state.priceVnd, 2500000);
    expect(state.durationMinutes, 240);
  });

  test('falls back to the package step when serviceId is unknown or hidden', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(
      photographerId: photographerId,
      serviceId: 's_unknown',
    );
    final state = container.read(bookingFlowControllerProvider(args));

    expect(state.step, BookingStep.service);
    expect(state.serviceId, isNull);
  });

  test('a single package is pre-selected but the step still shows', () async {
    final container = makeContainer(packages: [package1]);
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    final state = container.read(bookingFlowControllerProvider(args));

    expect(state.step, BookingStep.service);
    expect(state.serviceId, 's1');
    expect(state.canContinue, isTrue);
  });

  test('preselects the day from S02.06 only when it is today or later', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    // Yesterday: not preselected
    const argsYesterday = BookingFlowArgs(
      photographerId: photographerId,
      day: '2026-10-02',
    );
    final stateYesterday =
        container.read(bookingFlowControllerProvider(argsYesterday));
    expect(stateYesterday.day, isNull);

    // Today: preselected
    const argsToday = BookingFlowArgs(
      photographerId: photographerId,
      day: '2026-10-03',
    );
    final stateToday = container.read(bookingFlowControllerProvider(argsToday));
    expect(stateToday.day, '2026-10-03');

    // Future day: preselected
    const argsFuture = BookingFlowArgs(
      photographerId: photographerId,
      day: '2026-10-15',
    );
    final stateFuture = container.read(bookingFlowControllerProvider(argsFuture));
    expect(stateFuture.day, '2026-10-15');
  });

  test('changing the package to another duration clears the start time', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);

    ctrl.selectService(package1); // 120 mins
    ctrl.selectDay('2026-10-05');
    ctrl.selectStart('15:30');
    expect(container.read(bookingFlowControllerProvider(args)).start, '15:30');

    // Select package2 with 240 mins -> start time cleared
    ctrl.selectService(package2);
    expect(container.read(bookingFlowControllerProvider(args)).start, isNull);
  });

  test('changing the day clears the start time', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);

    ctrl.selectDay('2026-10-05');
    ctrl.selectStart('10:00');
    expect(container.read(bookingFlowControllerProvider(args)).start, '10:00');

    ctrl.selectDay('2026-10-06');
    expect(container.read(bookingFlowControllerProvider(args)).start, isNull);
  });

  test('the whole price is paid up front: deposit is the price, remaining is 0', () {
    const testPrices = [1, 4, 1500000, 1234567];
    for (final price in testPrices) {
      final (:deposit, :remaining) = depositFor(price);
      expect(deposit, price);
      expect(remaining, 0);
    }
  });

  test('place needs at least 3 graphemes', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    addTearDown(
      container.listen(bookingFlowControllerProvider(args), (_, _) {}).close,
    );
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);
    // The photographer's price series load before a day can be priced.
    await pumpEventQueue();

    ctrl.selectService(package1);
    ctrl.selectDay('2026-10-05');
    ctrl.selectStart('09:00');
    ctrl.next(); // datetime
    ctrl.next(); // place
    expect(container.read(bookingFlowControllerProvider(args)).step, BookingStep.place);

    ctrl.setPlace('Hồ'); // 2 graphemes
    expect(container.read(bookingFlowControllerProvider(args)).canContinue, isFalse);

    ctrl.setPlace('Hồ T'); // 4 graphemes
    expect(container.read(bookingFlowControllerProvider(args)).canContinue, isTrue);

    ctrl.setPlace('👨‍👩‍👧 x'); // emoji (1 grapheme) + space + x = 3 graphemes
    expect(container.read(bookingFlowControllerProvider(args)).canContinue, isTrue);
  });

  test('note is cut at 300 graphemes', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);

    final longNote = 'a' * 350;
    ctrl.setNote(longNote);
    expect(container.read(bookingFlowControllerProvider(args)).note.length, 300);
  });

  test('back walks review → place → datetime → service and returns false on the first step; choices survive', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    addTearDown(
      container.listen(bookingFlowControllerProvider(args), (_, _) {}).close,
    );
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);
    // The photographer's price series load before a day can be priced.
    await pumpEventQueue();

    ctrl.selectService(package1);
    ctrl.next();
    ctrl.selectDay('2026-10-05');
    ctrl.selectStart('09:00');
    ctrl.next();
    ctrl.setPlace('Công viên Gia Định');
    ctrl.next();

    expect(container.read(bookingFlowControllerProvider(args)).step, BookingStep.review);

    // review -> place
    expect(ctrl.back(), isTrue);
    expect(container.read(bookingFlowControllerProvider(args)).step, BookingStep.place);
    expect(container.read(bookingFlowControllerProvider(args)).placeName, 'Công viên Gia Định');

    // place -> datetime
    expect(ctrl.back(), isTrue);
    expect(container.read(bookingFlowControllerProvider(args)).step, BookingStep.datetime);
    expect(container.read(bookingFlowControllerProvider(args)).day, '2026-10-05');
    expect(container.read(bookingFlowControllerProvider(args)).start, '09:00');

    // datetime -> service
    expect(ctrl.back(), isTrue);
    expect(container.read(bookingFlowControllerProvider(args)).step, BookingStep.service);
    expect(container.read(bookingFlowControllerProvider(args)).serviceId, 's1');

    // service -> returns false
    expect(ctrl.back(), isFalse);
    expect(container.read(bookingFlowControllerProvider(args)).step, BookingStep.service);
  });

  test('next does nothing while canContinue is false', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);

    expect(container.read(bookingFlowControllerProvider(args)).canContinue, isFalse);
    ctrl.next();
    expect(container.read(bookingFlowControllerProvider(args)).step, BookingStep.service);
  });

  test("applyPackages marks priceChanged and updates the total when the chosen package's price moved", () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);

    ctrl.selectService(package1);
    expect(container.read(bookingFlowControllerProvider(args)).priceVnd, 1500000);
    expect(container.read(bookingFlowControllerProvider(args)).priceChanged, isFalse);

    // Packages updated with higher price for package1
    const updatedPackage1 = ServiceSummary(
      id: 's1',
      photographerId: photographerId,
      name: 'Gói Chân Dung',
      priceVnd: 1800000,
      durationMinutes: 120,
    );
    ctrl.applyPackages([updatedPackage1, package2]);

    final state = container.read(bookingFlowControllerProvider(args));
    expect(state.priceVnd, 1800000);
    expect(state.priceChanged, isTrue);
  });

  test('clearDay(taken: true) un-selects the day, remembers it in takenDays and goes back to datetime', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);
    addTearDown(
      container.listen(bookingFlowControllerProvider(args), (_, _) {}).close,
    );
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);
    // The photographer's price series load before a day can be priced.
    await pumpEventQueue();

    ctrl.selectService(package1);
    ctrl.next();
    ctrl.selectDay('2026-10-05');
    ctrl.selectStart('09:00');
    ctrl.next();
    ctrl.setPlace('Studio A');
    ctrl.next();

    expect(container.read(bookingFlowControllerProvider(args)).step, BookingStep.review);

    ctrl.clearDay('2026-10-05', taken: true);

    final state = container.read(bookingFlowControllerProvider(args));
    expect(state.step, BookingStep.datetime);
    expect(state.day, isNull);
    expect(state.start, isNull);
    expect(state.takenDays.contains('2026-10-05'), isTrue);
  });

  test('restores the flow after the phone detour', () async {
    final container = makeContainer();
    addTearDown(container.dispose);

    const args = BookingFlowArgs(photographerId: photographerId);

    // Listen to keep provider alive
    final sub = container.listen(bookingFlowControllerProvider(args), (_, _) {});
    addTearDown(sub.close);

    addTearDown(
      container.listen(bookingFlowControllerProvider(args), (_, _) {}).close,
    );
    final ctrl = container.read(bookingFlowControllerProvider(args).notifier);
    await pumpEventQueue();
    ctrl.selectService(package1);
    ctrl.next();
    ctrl.selectDay('2026-10-08');
    ctrl.selectStart('14:00');
    ctrl.next();
    ctrl.setPlace('Bảo tàng Mỹ thuật');

    // Detour happens, read again with same args
    final state = container.read(bookingFlowControllerProvider(args));
    expect(state.serviceId, 's1');
    expect(state.day, '2026-10-08');
    expect(state.start, '14:00');
    expect(state.placeName, 'Bảo tàng Mỹ thuật');
    expect(state.step, BookingStep.place);
  });

  group('payment', () {
    const args = BookingFlowArgs(photographerId: photographerId);

    Future<BookingFlowController> readyToPay(
      ProviderContainer container,
      List<SubmitOutcome> outcomes,
    ) async {
      final sub = container.listen(bookingFlowControllerProvider(args), (_, _) {});
      addTearDown(sub.close);
      final ctrl = container.read(bookingFlowControllerProvider(args).notifier);
      ctrl.outcomes.listen(outcomes.add);
      // The photographer's price series load before a day can be priced.
      await pumpEventQueue();
      ctrl.selectService(package1);
      ctrl.next();
      ctrl.selectDay('2026-10-05');
      ctrl.selectStart('09:00');
      ctrl.next();
      ctrl.setPlace('Studio A');
      ctrl.next();
      return ctrl;
    }

    test('the method defaults to the bank QR and setMethod changes it', () {
      final container = makeContainer();
      addTearDown(container.dispose);
      final sub = container.listen(bookingFlowControllerProvider(args), (_, _) {});
      addTearDown(sub.close);

      expect(container.read(bookingFlowControllerProvider(args)).method, PayMethod.bankQr);
      container
          .read(bookingFlowControllerProvider(args).notifier)
          .setMethod(PayMethod.zaloPay);
      expect(container.read(bookingFlowControllerProvider(args)).method, PayMethod.zaloPay);
    });

    test('the amount to pay is the whole price', () {
      final container = makeContainer();
      addTearDown(container.dispose);
      final sub = container.listen(bookingFlowControllerProvider(args), (_, _) {});
      addTearDown(sub.close);
      container.read(bookingFlowControllerProvider(args).notifier).selectService(package1);

      expect(container.read(bookingFlowControllerProvider(args)).payVnd, 1500000);
    });

    test('submit creates the booking then a payment with the chosen method', () async {
      final repo = FakeBookingRepository();
      final container = makeContainer(bookings: repo);
      addTearDown(container.dispose);
      final outcomes = <SubmitOutcome>[];
      final ctrl = await readyToPay(container, outcomes);

      ctrl.setMethod(PayMethod.momo);
      await ctrl.submit();

      expect(repo.createCalls, hasLength(1));
      expect(repo.paymentCalls, [(bookingId: 'booking_1', method: PayMethod.momo)]);
    });

    group('contribution discount (be#202)', () {
      FakeBookingRepository discounted() => FakeBookingRepository()
        ..draftDeposit = 1500000
        ..draftDiscount = 150000;

      test('a draft without a discount (or with 0) pays in one tap', () async {
        for (final discount in [null, 0]) {
          final repo = FakeBookingRepository()..draftDiscount = discount;
          final container = makeContainer(bookings: repo);
          addTearDown(container.dispose);
          final outcomes = <SubmitOutcome>[];
          final ctrl = await readyToPay(container, outcomes);
          await ctrl.submit();
          await pumpEventQueue();
          expect(repo.createCalls, hasLength(1));
          expect(repo.paymentCalls, hasLength(1));
          expect(outcomes.single, isA<GoToPayment>());
        }
      });

      test('a draft with one stops to show it; the second tap pays the same '
          'draft', () async {
        final repo = discounted();
        final container = makeContainer(bookings: repo);
        addTearDown(container.dispose);
        final outcomes = <SubmitOutcome>[];
        final ctrl = await readyToPay(container, outcomes);

        await ctrl.submit();
        await pumpEventQueue();
        var state = container.read(bookingFlowControllerProvider(args));
        expect(repo.paymentCalls, isEmpty);
        expect(outcomes, isEmpty);
        expect(state.phase, SubmitPhase.idle);
        expect(state.discountVnd, 150000);
        expect(state.bookingId, 'booking_1');
        expect(state.canContinue, isTrue);

        // The method is chosen with the payment: it keeps the draft.
        ctrl.setMethod(PayMethod.momo);
        await ctrl.submit();
        await pumpEventQueue();
        state = container.read(bookingFlowControllerProvider(args));
        expect(repo.createCalls, hasLength(1));
        expect(repo.paymentCalls, [
          (bookingId: 'booking_1', method: PayMethod.momo),
        ]);
        final go = outcomes.single as GoToPayment;
        expect(go.checkout.amount, 1350000);
      });

      test('the discount is gone at payment: the new total is confirmed first; '
          'declining stays with the full price', () async {
        // 0 or absent: both mean the payment has none.
        for (final kept in [0, null]) {
          final repo = discounted()..paymentDiscount = (_) => kept;
          final container = makeContainer(bookings: repo);
          addTearDown(container.dispose);
          final outcomes = <SubmitOutcome>[];
          final ctrl = await readyToPay(container, outcomes);
          await ctrl.submit();
          await ctrl.submit();
          await pumpEventQueue();

          final ask = outcomes.single as ConfirmTotal;
          expect(ask.before, 1350000);
          expect(ask.after, 1500000);
          expect(
            container.read(bookingFlowControllerProvider(args)).busy,
            isTrue,
          );

          ctrl.declineTotal(ask);
          final state = container.read(bookingFlowControllerProvider(args));
          expect(state.busy, isFalse);
          expect(state.discountVnd, 0);
          expect(state.bookingId, 'booking_1');

          // The full price was shown this time: no second question.
          await ctrl.submit();
          await pumpEventQueue();
          expect(outcomes, hasLength(2));
          expect(outcomes.last, isA<GoToPayment>());
          expect(repo.createCalls, hasLength(1));
        }
      });

      test('accepting the new total goes on with the payment already open',
          () async {
        final repo = discounted()..paymentDiscount = (_) => 0;
        final container = makeContainer(bookings: repo);
        addTearDown(container.dispose);
        final outcomes = <SubmitOutcome>[];
        final ctrl = await readyToPay(container, outcomes);
        await ctrl.submit();
        await ctrl.submit();
        await pumpEventQueue();
        ctrl.confirmTotal(outcomes.single as ConfirmTotal);
        await pumpEventQueue();
        expect((outcomes.last as GoToPayment).checkout.amount, 1500000);
        expect(repo.paymentCalls, hasLength(1));
      });

      test('a failed payment keeps the draft and its discount', () async {
        final repo = discounted();
        final container = makeContainer(bookings: repo);
        addTearDown(container.dispose);
        final ctrl = await readyToPay(container, []);
        await ctrl.submit();
        repo.nextPaymentError = BookingErrorCode.network;
        await ctrl.submit();
        final state = container.read(bookingFlowControllerProvider(args));
        expect(state.bookingId, 'booking_1');
        expect(state.discountVnd, 150000);
      });

      test('changing what the draft was made of drops it and its discount; '
          'the same value does not', () async {
        final changes = <String, void Function(BookingFlowController)>{
          'package': (c) => c.selectService(package2),
          'day': (c) => c.selectDay('2026-10-06'),
          'start': (c) => c.selectStart('10:00'),
          'place': (c) => c.setPlace('Studio B'),
          'note': (c) => c.setNote('Có bé 2 tuổi'),
          'phone': (c) => c.setPhone('+84987654321'),
          'tickets': (c) => c.setEntryOn(false),
        };
        for (final MapEntry(key: name, value: change) in changes.entries) {
          final repo = discounted();
          final container = makeContainer(bookings: repo);
          addTearDown(container.dispose);
          final ctrl = await readyToPay(container, []);
          await ctrl.submit();
          ctrl
            ..selectDay('2026-10-05')
            ..selectStart('09:00')
            ..setPlace('Studio A')
            ..setNote('');
          var state = container.read(bookingFlowControllerProvider(args));
          expect(state.discountVnd, 150000, reason: name);
          change(ctrl);
          state = container.read(bookingFlowControllerProvider(args));
          expect(state.bookingId, isNull, reason: name);
          expect(state.discountVnd, isNull, reason: name);
        }
      });
    });

    test('GoToPayment carries the booking id and the checkout', () async {
      final repo = FakeBookingRepository();
      final container = makeContainer(bookings: repo);
      addTearDown(container.dispose);
      final outcomes = <SubmitOutcome>[];
      final ctrl = await readyToPay(container, outcomes);

      await ctrl.submit();
      await Future<void>.delayed(Duration.zero);

      expect(outcomes, hasLength(1));
      final go = outcomes.single as GoToPayment;
      expect(go.bookingId, 'booking_1');
      expect(go.checkout.paymentId, 'pay_booking_1');
      expect(go.checkout.method, PayMethod.bankQr);
      expect(go.checkout.transferCode, 'PB 7F3K2Q');
      expect(go.checkout.payUrl, isNull);
    });

    test('payment_attempts_exceeded keeps the review step and forgets the draft', () async {
      final repo = FakeBookingRepository()
        ..nextPaymentError = BookingErrorCode.paymentAttemptsExceeded;
      final container = makeContainer(bookings: repo);
      addTearDown(container.dispose);
      final outcomes = <SubmitOutcome>[];
      final ctrl = await readyToPay(container, outcomes);

      await ctrl.submit();
      await Future<void>.delayed(Duration.zero);

      final state = container.read(bookingFlowControllerProvider(args));
      expect(state.error, BookingErrorCode.paymentAttemptsExceeded);
      expect(state.step, BookingStep.review);
      expect(state.phase, SubmitPhase.idle);
      expect(state.bookingId, isNull);
      expect(outcomes, isEmpty);
    });

    test('blocked clears the draft id and goes idle with error blocked; the profile is not re-read', () async {
      final repo = FakeBookingRepository()
        ..nextPaymentError = BookingErrorCode.blocked;
      var profileReads = 0;
      final container = ProviderContainer(
        overrides: [
          clockProvider.overrideWithValue(() => today),
          calendarTodayProvider.overrideWithValue(today),
          priceRuleRepositoryProvider.overrideWithValue(FakePriceRuleRepository()),
          profilePackagesProvider(photographerId).overrideWithValue(
            const AsyncData([package1, package2]),
          ),
          currentContactProvider.overrideWithValue(
            const AsyncData(UserContact(phone: '+84912345678')),
          ),
          bookingRepositoryProvider.overrideWithValue(repo),
          photographerProfileProvider(photographerId).overrideWith((ref) async {
            profileReads++;
            throw StateError('not needed');
          }),
        ],
      );
      addTearDown(container.dispose);
      final profileSub = container.listen(
        photographerProfileProvider(photographerId),
        (_, _) {},
      );
      addTearDown(profileSub.close);
      await Future<void>.delayed(Duration.zero);
      final readsBefore = profileReads;
      final outcomes = <SubmitOutcome>[];
      final ctrl = await readyToPay(container, outcomes);

      await ctrl.submit();
      await Future<void>.delayed(Duration.zero);

      final state = container.read(bookingFlowControllerProvider(args));
      expect(state.error, BookingErrorCode.blocked);
      expect(state.step, BookingStep.review);
      expect(state.phase, SubmitPhase.idle);
      expect(state.bookingId, isNull);
      expect(outcomes, isEmpty);
      expect(profileReads, readsBefore);
    });

    test('a not_accepting_orders refusal clears the pool cache', () async {
      final repo = FakeBookingRepository()
        ..nextPaymentError = BookingErrorCode.notAcceptingOrders;
      final pool = FakePhotographerRepository();
      final container = makeContainer(bookings: repo, poolCache: pool);
      addTearDown(container.dispose);
      final outcomes = <SubmitOutcome>[];
      final ctrl = await readyToPay(container, outcomes);

      expect(pool.invalidateCalls, 0);
      await ctrl.submit();
      await Future<void>.delayed(Duration.zero);

      final state = container.read(bookingFlowControllerProvider(args));
      expect(state.error, BookingErrorCode.notAcceptingOrders);
      expect(pool.invalidateCalls, 1);
    });

    group('#430 backups', () {
      BackupCandidate cand(String id, {int price = 1500000}) => BackupCandidate(
        photographer: PhotographerSummary(id: id, displayName: 'Thợ $id'),
        serviceId: 'svc_$id',
        serviceName: 'Gói $id',
        price: price,
      );

      test('a third toggle is refused when maxBackups is 2; a second tap unpicks', () async {
        final container = makeContainer();
        addTearDown(container.dispose);
        final ctrl = await readyToPay(container, []);

        ctrl.toggleBackup(cand('b1'));
        ctrl.toggleBackup(cand('b2'));
        ctrl.toggleBackup(cand('b3'));
        expect(
          container.read(bookingFlowControllerProvider(args)).backups.map((c) => c.photographer.id),
          ['b1', 'b2'],
        );
        ctrl.toggleBackup(cand('b1'));
        expect(
          container.read(bookingFlowControllerProvider(args)).backups.map((c) => c.photographer.id),
          ['b2'],
        );
      });

      test('maxBackups follows the bookingQueue config', () async {
        final container = makeContainer(
          extra: [
            bookingQueueConfigProvider.overrideWithValue(
              const BookingQueueConfig(
                maxBackups: 1,
                backupAcceptMinutes: 120,
                nudgeMinutes: 15,
                warnBeforeMinutes: 60,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);
        final ctrl = await readyToPay(container, []);
        ctrl.toggleBackup(cand('b1'));
        ctrl.toggleBackup(cand('b2'));
        expect(container.read(bookingFlowControllerProvider(args)).backups, hasLength(1));
      });

      test('changing the day, the start or the place clears the chosen backups', () async {
        final container = makeContainer();
        addTearDown(container.dispose);
        final ctrl = await readyToPay(container, []);
        BookingFlowState read() => container.read(bookingFlowControllerProvider(args));

        ctrl.toggleBackup(cand('b1'));
        ctrl.selectDay('2026-10-06');
        expect(read().backups, isEmpty);

        ctrl.toggleBackup(cand('b1'));
        ctrl.selectStart('10:00');
        expect(read().backups, isEmpty);

        ctrl.toggleBackup(cand('b1'));
        ctrl.setPlace('Studio B');
        expect(read().backups, isEmpty);
      });

      test('backups are allowed only on a plain package booking', () {
        const plain = BookingFlowState(step: BookingStep.review, serviceId: 's1');
        expect(plain.backupsAllowed, isTrue);
        expect(plain.copyWith(picks: {'a1': 1}).backupsAllowed, isFalse);
        expect(plain.copyWith(pickupName: 'Nhà').backupsAllowed, isFalse);
        final spot = SpotBookingContext(
          schedule: spotBookingSchedule(),
          spotName: 'Hồ',
          lat: 1,
          lng: 2,
        );
        expect(plain.copyWith(spot: spot).backupsAllowed, isFalse);
      });

      test('submit sends the chosen backups', () async {
        final repo = FakeBookingRepository();
        final container = makeContainer(bookings: repo);
        addTearDown(container.dispose);
        final ctrl = await readyToPay(container, []);

        ctrl.toggleBackup(cand('b1'));
        ctrl.toggleBackup(cand('b2'));
        await ctrl.submit();

        expect(repo.createCalls.single.backups, const [
          (photographerId: 'b1', serviceId: 'svc_b1'),
          (photographerId: 'b2', serviceId: 'svc_b2'),
        ]);
      });

      test('submit without backups sends none', () async {
        final repo = FakeBookingRepository();
        final container = makeContainer(bookings: repo);
        addTearDown(container.dispose);
        final ctrl = await readyToPay(container, []);
        await ctrl.submit();
        expect(repo.createCalls.single.backups, isEmpty);
      });

      test('backup_unavailable clears backups and stays on review', () async {
        final repo = FakeBookingRepository()
          ..nextError = BookingErrorCode.backupUnavailable;
        final container = makeContainer(bookings: repo);
        addTearDown(container.dispose);
        final ctrl = await readyToPay(container, []);
        ctrl.toggleBackup(cand('b1'));

        await ctrl.submit();

        final state = container.read(bookingFlowControllerProvider(args));
        expect(state.error, BookingErrorCode.backupUnavailable);
        expect(state.step, BookingStep.review);
        expect(state.phase, SubmitPhase.idle);
        expect(state.backups, isEmpty);
        expect(state.bookingId, isNull);
      });

      test('the server code backup_unavailable maps to backupUnavailable', () {
        expect(
          bookingErrorOf(const BookingException('backup_unavailable')),
          BookingErrorCode.backupUnavailable,
        );
      });
    });
  });
}
