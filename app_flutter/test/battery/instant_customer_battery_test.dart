// Battery guards for the customer side of Chụp ngay (plan #79,
// docs/superpowers/plans/2026-10-02-final-battery-performance.md, "Chụp ngay
// customer" rows D and E): the location is read once on S13.01; S13.02,
// S13.03, S13.05 and S13.06 schedule no frames at rest with reduce-motion on;
// leaving S13.05 closes the request and track listeners; nothing polls (the
// server ticks are one-shot per deadline, InstantTickScheduler); going to the
// background and back costs at most one tick.
import 'package:flutter/foundation.dart' show Key;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/features/instant/instant_ticks.dart';

import '../support/ads_world.dart';
import '../support/idle.dart';
import '../support/instant_customer_world.dart';

const _minhTri = InstantParty(
  id: 'p1',
  name: 'Minh Trí',
  verified: true,
  tomatoPct: 97,
  reviewCount: 58,
  completedCount: 112,
);

/// S13.03: two invites still open, a 10 minute search deadline.
InstantRequest _waiting() =>
    customerRequestOf(
      status: InstantStatus.searching,
      committed: true,
    ).copyWith(
      paid: true,
      offers: [
        InstantOfferRow(
          photographerId: 'p1',
          name: 'Minh Trí',
          tomatoPct: 97,
          reviewCount: 58,
          etaMinutes: 9,
          outcome: OfferOutcome.pending,
          expiresAt: instantNow.add(const Duration(seconds: 42)),
        ),
        InstantOfferRow(
          photographerId: 'p2',
          name: 'Hồng Nhung',
          tomatoPct: 91,
          reviewCount: 40,
          etaMinutes: 14,
          outcome: OfferOutcome.pending,
          expiresAt: instantNow.add(const Duration(seconds: 30)),
        ),
      ],
      invitedTotal: 2,
      roundsWithInvites: 1,
      searchDeadlineAt: instantNow.add(const Duration(minutes: 10)),
    );

/// S13.05 / S13.06: Minh Trí assigned 70 s ago (past the match moment).
InstantRequest _assigned(
  InstantStatus status, {
  Duration lateIn = const Duration(hours: 2),
}) => customerRequestOf(status: status, committed: true).copyWith(
  paid: true,
  photographerId: 'p1',
  photographer: _minhTri,
  chatId: 'chat_cus1_p1',
  etaMinutes: 9,
  assignedAt: instantNow.subtract(const Duration(seconds: 70)),
  freeCancelUntil: instantNow.subtract(const Duration(seconds: 10)),
  lateDeadlineAt: instantNow.add(lateIn),
  startedRouteAt: status == InstantStatus.assigned
      ? null
      : instantNow.subtract(const Duration(minutes: 1)),
  arrivedAt: status == InstantStatus.inProgress
      ? instantNow.subtract(const Duration(minutes: 5))
      : null,
  startedAt: status == InstantStatus.inProgress
      ? instantNow.subtract(const Duration(minutes: 2))
      : null,
  shootEndsAt: status == InstantStatus.inProgress
      ? instantNow.add(const Duration(minutes: 58))
      : null,
);

InstantTrack _still() => InstantTrack(
  lat: taoDan.lat - 0.0054,
  lng: taoDan.lng,
  accuracyM: 12,
  at: instantNow,
);

/// The OS sends these when the app goes to the background and comes back.
Future<void> _backgroundAndBack(WidgetTester tester) async {
  for (final state in ['paused', 'resumed']) {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'flutter/lifecycle',
      const StringCodec().encodeMessage('AppLifecycleState.$state'),
      (_) {},
    );
    await tester.pump();
  }
}

/// The photographer is 600 m away and the request is in [status]; the track is
/// already known so the screen is at rest.
Future<GoRouter> _pumpTracking(
  WidgetTester tester,
  InstantCustomerWorld w, {
  InstantStatus status = InstantStatus.enRoute,
}) {
  w.repo.emitTrack('req1', _still());
  return pumpInstantFlow(tester, w, request: _assigned(status));
}

void main() {
  group('settled S13.02 to S13.06 leave the frame loop (reduce motion)', () {
    testWidgets('S13.02 choosing', (tester) async {
      final w = InstantCustomerWorld();
      await pumpInstantFlow(tester, w);
      await expectIdle(tester);
    });

    testWidgets('S13.03 waiting for answers', (tester) async {
      final w = InstantCustomerWorld();
      await pumpInstantFlow(tester, w, request: _waiting());
      // The countdown text is the one thing that moves; once the invites
      // expired and nothing is pending the screen must be still.
      await w.base.wait(tester, const Duration(minutes: 2));
      w.repo.emitRequest(
        'req1',
        _waiting().copyWith(
          offers: [
            const InstantOfferRow(
              photographerId: 'p1',
              name: 'Minh Trí',
              tomatoPct: 97,
              reviewCount: 58,
              etaMinutes: 9,
              outcome: OfferOutcome.expired,
            ),
          ],
        ),
      );
      await tester.pump();
      await expectIdle(tester);
    });

    testWidgets('S13.03 with a sponsor card stays idle (#431)', (tester) async {
      final ads = AdsWorld(next: sponsoredAd(), network: TestAdNetwork());
      final w = InstantCustomerWorld(extra: ads.adOverrides);
      await pumpInstantFlow(tester, w, request: _waiting());
      await w.base.wait(tester, const Duration(minutes: 2));
      w.repo.emitRequest(
        'req1',
        _waiting().copyWith(
          offers: [
            const InstantOfferRow(
              photographerId: 'p1',
              name: 'Minh Trí',
              tomatoPct: 97,
              reviewCount: 58,
              etaMinutes: 9,
              outcome: OfferOutcome.expired,
            ),
          ],
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('waiting-ad-slot')), findsOneWidget);
      await expectIdle(tester);
    });

    testWidgets('S13.05 tracking, photographer still', (tester) async {
      final w = InstantCustomerWorld();
      await _pumpTracking(tester, w);
      await expectIdle(tester);
    });

    testWidgets('S13.05 arrived', (tester) async {
      final w = InstantCustomerWorld();
      await _pumpTracking(tester, w, status: InstantStatus.arrived);
      await expectIdle(tester);
    });

    testWidgets('S13.06 shooting', (tester) async {
      final w = InstantCustomerWorld();
      await pumpInstantFlow(
        tester,
        w,
        request: _assigned(InstantStatus.inProgress),
      );
      await expectIdle(tester);
    });
  });

  group('the waiting loader', () {
    testWidgets('S13.03 stops animating once no invite is open', (
      tester,
    ) async {
      final w = InstantCustomerWorld();
      await pumpInstantFlow(
        tester,
        w,
        request: _waiting(),
        disableAnimations: false,
      );
      // With motion on and an invite open the loader waves: a ticker runs.
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, greaterThan(0));

      // Nobody is looking any more: the wave stops.
      w.repo.emitRequest(
        'req1',
        _waiting().copyWith(
          offers: [
            const InstantOfferRow(
              photographerId: 'p1',
              name: 'Minh Trí',
              tomatoPct: 97,
              reviewCount: 58,
              etaMinutes: 9,
              outcome: OfferOutcome.declined,
            ),
          ],
        ),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('S13.03 leaves no ticker behind when it matches', (
      tester,
    ) async {
      final w = InstantCustomerWorld();
      await pumpInstantFlow(
        tester,
        w,
        request: _waiting(),
        disableAnimations: false,
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, greaterThan(0));

      // Someone accepts: S13.04 shows, then S13.05; with no moving part.
      w.repo.emitTrack('req1', _still());
      w.repo.emitRequest('req1', _assigned(InstantStatus.enRoute));
      await tester.pump();
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 10),
      );
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

  group('S13.01 asks for the position once', () {
    testWidgets('one fix on open, no stream, none after leaving', (
      tester,
    ) async {
      final w = InstantCustomerWorld();
      final router = await pumpInstantCustomer(tester, w);
      expect(w.location.fixCalls, 1);
      expect(w.location.watchCalls, 0);

      await w.base.wait(tester, const Duration(minutes: 5));
      expect(w.location.fixCalls, 1, reason: 'no re-read while it is open');

      router.go('/home');
      await settleInstant(tester);
      await w.base.wait(tester, const Duration(minutes: 5));
      expect(w.location.fixCalls, 1);
      expect(w.location.watchCalls, 0, reason: 'no position stream opened');
      expect(w.location.highAccuracyFixCalls, 0);
    });
  });

  group('leaving S13.05', () {
    testWidgets('closes the track and request listeners and stops frames', (
      tester,
    ) async {
      final w = InstantCustomerWorld();
      final router = await _pumpTracking(tester, w);
      expect(w.repo.isTrackWatched('req1'), isTrue);

      router.go('/home');
      await settleInstant(tester);

      expect(w.repo.isTrackWatched('req1'), isFalse);
      expect(w.repo.callsOf('tick'), isEmpty);
      await expectIdle(tester);
      await w.base.wait(tester, const Duration(minutes: 5));
      expect(tester.binding.hasScheduledFrame, isFalse);
      expect(tester.binding.transientCallbackCount, 0);
      expect(w.repo.requestWatches('req1'), 1);
    });
  });

  group('no polling', () {
    testWidgets('S13.03 ticks only at its deadlines', (tester) async {
      final w = InstantCustomerWorld();
      final request = _waiting();
      await pumpInstantFlow(tester, w, request: request);
      final deadlines = instantTickDeadlines(request).length;

      await w.base.wait(tester, const Duration(minutes: 15));

      expect(w.repo.callsOf('tick').length, lessThanOrEqualTo(deadlines));
      expect(w.repo.callsOf('checkPayment'), isEmpty);
      expect(w.repo.requestWatches('req1'), 1);
      expect(
        w.repo.calls.map((c) => c.name).toSet().difference({'tick'}),
        isEmpty,
        reason: 'nothing else asks the repository while waiting',
      );
    });

    testWidgets('S13.05 makes no repository call and keeps one listener', (
      tester,
    ) async {
      final w = InstantCustomerWorld();
      await _pumpTracking(tester, w);
      // The point goes stale and the late line may show; still no polling.
      await w.base.wait(tester, const Duration(minutes: 15));

      expect(w.repo.calls, isEmpty);
      expect(w.repo.requestWatches('req1'), 1);
      expect(w.repo.isTrackWatched('req1'), isTrue);
    });

    testWidgets('S13.06 ticks once, at shootEndsAt', (tester) async {
      final w = InstantCustomerWorld();
      final r = _assigned(InstantStatus.inProgress)
          .copyWith(shootEndsAt: instantNow.add(const Duration(minutes: 10)));
      await pumpInstantFlow(tester, w, request: r);
      await w.base.wait(tester, const Duration(minutes: 9));
      expect(w.repo.callsOf('tick'), isEmpty);
      await w.base.wait(tester, const Duration(minutes: 6));
      expect(w.repo.callsOf('tick'), hasLength(1));
      expect(w.repo.requestWatches('req1'), 1);
    });
  });

  group('background and back on S13.05', () {
    testWidgets('costs at most one tick and no re-subscribe', (tester) async {
      final w = InstantCustomerWorld();
      await _pumpTracking(tester, w);
      final watches = w.repo.requestWatches('req1');

      await _backgroundAndBack(tester);
      await settleInstant(tester);
      await _backgroundAndBack(tester);
      await settleInstant(tester);

      // One tick per resume, nothing else.
      expect(w.repo.callsOf('tick').length, lessThanOrEqualTo(2));
      expect(
        w.repo.calls.map((c) => c.name).toSet().difference({'tick'}),
        isEmpty,
      );
      expect(w.repo.requestWatches('req1'), watches);
      expect(w.repo.isTrackWatched('req1'), isTrue);
      await expectIdle(tester);
    });

    testWidgets('a single round trip makes exactly one tick', (tester) async {
      final w = InstantCustomerWorld();
      await _pumpTracking(tester, w);
      await _backgroundAndBack(tester);
      await settleInstant(tester);
      expect(w.repo.callsOf('tick'), hasLength(1));
    });
  });
}
