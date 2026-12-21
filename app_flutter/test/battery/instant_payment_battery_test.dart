// test/battery/instant_payment_battery_test.dart
//
// #79, plan I6 (payments, Task 18) on the Phase 2 code: while the customer
// pays in another app (bank or wallet) the app runs no periodic timer, makes no
// repository call and does not poll. On return it checks the payment once (the
// flow screen) and shows what the request listener says; leaving the screen
// closes everything.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/features/instant/instant_flow_screen.dart';
import 'package:photobooking/features/payment/qr_checkout_view.dart';

import '../support/instant_customer_world.dart';
import '../support/instant_work_world.dart' show InstantClock;

/// An [InstantClock] that counts reads: the `nowTickerProvider` timer reads it
/// every second, so a read while hidden is a timer that kept running.
class _CountingClock extends InstantClock {
  _CountingClock() : super();

  int reads = 0;
  late DateTime _now = instantNow;

  @override
  DateTime get now {
    reads++;
    return _now;
  }

  @override
  set now(DateTime value) => _now = value;

  /// Moves time without counting as a read (the test's own clock), pumping
  /// in 10 s steps like `InstantWorld.wait`.
  Future<void> advance(WidgetTester tester, Duration d) async {
    for (
      var left = d;
      left > Duration.zero;
      left -= const Duration(seconds: 10)
    ) {
      final step = left < const Duration(seconds: 10)
          ? left
          : const Duration(seconds: 10);
      _now = _now.add(step);
      await tester.pump(step);
    }
  }
}

Future<void> _lifecycle(WidgetTester tester, List<String> states) async {
  for (final s in states) {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/lifecycle',
      const StringCodec().encodeMessage('AppLifecycleState.$s'),
      (_) {},
    );
    await tester.pump();
  }
}

/// The OS sends inactive, hidden, paused when the user goes to the bank app.
Future<void> _toBackground(WidgetTester tester) =>
    _lifecycle(tester, ['inactive', 'hidden', 'paused']);

/// ... and hidden, inactive, resumed when they come back.
Future<void> _toForeground(WidgetTester tester) =>
    _lifecycle(tester, ['hidden', 'inactive', 'resumed']);

InstantRequest _pending() => customerRequestOf(
  status: InstantStatus.pendingPayment,
  pendingInviteIds: ['p1', 'p3'],
  payMethod: PayMethod.bankQr,
);

InstantRequest _paid() => customerRequestOf(
  status: InstantStatus.searching,
  paid: true,
  committed: true,
  pendingInviteIds: ['p1', 'p3'],
);

/// Every call the app could make to a server, in one number.
int _calls(InstantCustomerWorld w) =>
    w.repo.calls.length +
    w.payments.instructionCalls.length +
    w.payments.confirms.length;

/// S04.04 for `req1`, QR checkout open, the app in the foreground.
Future<_Pay> _openQr(WidgetTester tester) async {
  final clock = _CountingClock();
  final world = InstantCustomerWorld(clock: clock);
  world.repo.emitRequest('req1', _pending());
  world.repo.inviteResult = InstantPaymentNeeded(
    instructions: instantInstructionsOf(),
    amountVnd: 690000,
  );
  final router = await pumpInstantCustomer(
    tester,
    world,
    push: '/instant/req1/pay',
  );
  expect(find.byType(QrCheckoutView), findsOneWidget);
  return (world: world, clock: clock, router: router);
}

typedef _Pay = ({
  InstantCustomerWorld world,
  _CountingClock clock,
  dynamic router,
});

String _pill(WidgetTester tester) => tester
    .widget<CountdownPill>(find.byType(CountdownPill))
    .remaining
    .inSeconds
    .toString();

void main() {
  group('S04.04 QR checkout for an instant request', () {
    testWidgets('while the bank app is in front: no timer, no call, a frozen countdown; '
        'back: the result comes from the listener', (tester) async {
      final p = await _openQr(tester);
      final world = p.world;
      final shown = _pill(tester);
      final callsBefore = _calls(world);

      await _toBackground(tester);
      final readsHidden = p.clock.reads;
      await p.clock.advance(tester, const Duration(minutes: 15));

      expect(
        p.clock.reads,
        readsHidden,
        reason: 'the 1 s now ticker kept running while hidden',
      );
      expect(_calls(world), callsBefore, reason: 'a call while hidden');
      expect(_pill(tester), shown, reason: 'the countdown moved while hidden');

      // The gateway's IPN: the server marks the request paid while we are away.
      world.repo.emitRequest('req1', _paid());
      await _toForeground(tester);
      await settleInstant(tester);

      final checks = world.repo.callsOf('checkPayment').length;
      expect(checks, lessThanOrEqualTo(1));
      expect(world.repo.callsOf('tick'), isEmpty);
      // S04.04 moved on to the request, paid (the waiting view).
      expect(find.byType(QrCheckoutView), findsNothing);
      expect(p.router.state.uri.toString(), startsWith('/instant/req1'));
      expect(find.byType(InstantFlowScreen), findsOneWidget);
      expect(world.repo.callsOf('checkPayment').length, lessThanOrEqualTo(1));
    });

    testWidgets(
      'back from the bank app without a result: one fresh now, the countdown '
      'catches up, no call',
      (tester) async {
        final p = await _openQr(tester);
        final shown = _pill(tester);
        final callsBefore = _calls(p.world);

        await _toBackground(tester);
        await p.clock.advance(tester, const Duration(minutes: 5));
        expect(_pill(tester), shown);

        await _toForeground(tester);
        await tester.pump();
        expect(_pill(tester), isNot(shown), reason: 'no fresh now on show');
        expect(_calls(p.world), callsBefore);
      },
    );

    testWidgets('settled and hidden: no frame is scheduled', (tester) async {
      final p = await _openQr(tester);
      await _toBackground(tester);
      final readsHidden = p.clock.reads;
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 5));
      expect(
        tester.binding.hasScheduledFrame,
        isFalse,
        reason: 'the countdown woke the engine while the app is hidden',
      );
      expect(tester.binding.transientCallbackCount, 0);
      expect(p.clock.reads, readsHidden);
    });

    testWidgets('leaving the screen closes the ticker and the listener', (
      tester,
    ) async {
      final p = await _openQr(tester);
      final watching = p.world.repo.requestWatches('req1');
      expect(watching, greaterThan(0));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
      final reads = p.clock.reads;
      await tester.pump(const Duration(minutes: 1));
      expect(p.clock.reads, reads, reason: 'a timer outlived the screen');
      // No new emission reaches anything (nothing re-subscribes).
      p.world.repo.emitRequest('req1', _paid());
      await tester.pump(const Duration(seconds: 1));
      expect(p.world.repo.requestWatches('req1'), watching);
      // The framework fails the test on a pending timer at its end.
    });
  });

  group('InstantFlowScreen on a request waiting for payment', () {
    testWidgets(
      'hidden 15 minutes: no check, no tick, no new listener; back: exactly '
      'one check, then the listener shows the paid request',
      (tester) async {
        final world = InstantCustomerWorld();
        await pumpInstantFlow(tester, world, request: _pending());
        expect(world.repo.callsOf('checkPayment'), isEmpty);
        final watches = world.repo.requestWatches('req1');
        final callsBefore = world.repo.calls.length;

        await _toBackground(tester);
        await world.base.wait(tester, const Duration(minutes: 15));
        expect(world.repo.callsOf('checkPayment'), isEmpty);
        expect(world.repo.callsOf('tick'), isEmpty);
        expect(world.repo.calls.length, callsBefore);
        expect(world.repo.requestWatches('req1'), watches);

        await _toForeground(tester);
        await settleInstant(tester);
        expect(world.repo.callsOf('checkPayment'), hasLength(1));
        expect(
          world.repo.callsOf('checkPayment').single.args['requestId'],
          'req1',
        );

        // The IPN reaches the listener (the check itself answered false).
        world.repo.emitRequest('req1', _paid());
        await settleInstant(tester);
        expect(world.repo.callsOf('checkPayment'), hasLength(1));
        expect(
          tester.widget<ScreenCode>(find.byType(ScreenCode).last).code,
          ScreenCodes.instantSearching,
        );
        expect(world.repo.requestWatches('req1'), watches);
      },
    );

    testWidgets('leaving the screen closes the scheduler and the listener', (
      tester,
    ) async {
      final world = InstantCustomerWorld();
      await pumpInstantFlow(tester, world, request: _pending());
      final watches = world.repo.requestWatches('req1');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
      final calls = world.repo.calls.length;

      // A resume after the screen is gone calls nothing.
      await _toBackground(tester);
      await _toForeground(tester);
      await tester.pump(const Duration(minutes: 20));
      expect(world.repo.calls.length, calls);
      expect(world.repo.requestWatches('req1'), watches);
    });
  });
}
