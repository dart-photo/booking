// Battery and network guards for the Chụp ngay (instant) dispatch client
// side. Guards plan #79 "Battery and network impact on the app" (final
// battery-performance plan, from I2 dispatch-core Task 12 and I3
// dispatch-service Task 16; the server benchmarks live in booking-be, only the
// app-side budgets are ours):
//
//  * no polling anywhere: status, offers and position arrive through
//    realtime-backed watchers (`watchQuery` on a `RealtimeChannel`);
//  * while en route a fix at most every 16 s (server accepts one per 15 s,
//    and never more than one per 5 s);
//  * while available the presence heartbeat is re-sent only when moved > 300 m
//    or every 5 minutes, never in the background;
//  * the position bodies stay small (radio time on 3G/4G).
import 'dart:async';
import 'dart:convert';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/instant/http_instant_repository.dart';
import 'package:photobooking/data/instant/instant_topics.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/features/instant_work/live_shutter_heartbeat.dart';
import 'package:photobooking/features/instant_work/route_tracker.dart';

import '../data/http/mock_api.dart';
import '../support/fake_instant_repository.dart';
import '../support/instant_work_world.dart';

// ---- budgets ------------------------------------------------------------------

/// The server refuses more than one track fix per 5 s (429); the app must be
/// well above that so a buggy client cannot drain battery or quota.
const _serverTrackLimit = Duration(seconds: 5);

/// A standing-still courier writes one fix per max-silence (60 s).
const _trackMaxSilence = Duration(seconds: 60);

/// A burst of realtime events collapses into at most this many refetches
/// (one in flight + one trailing).
const _burstFetchBudget = 2;

/// Heartbeat: re-sent every 5 minutes when standing still.
const _heartbeatMaxSilence = Duration(minutes: 5);

/// Request body budget for a position write (client side of I3's payload
/// table: track <= 140 B on the wire, with a little room for the heading).
const _positionBodyBudgetBytes = 160;

const _debounce = Duration(milliseconds: 300);

// ---- watcher rig ----------------------------------------------------------------

Map<String, Object?> _requestJson() => {
  'id': 'req1',
  'customerId': 'cus1',
  'customerName': 'Lan',
  'customerAvatarUrl': null,
  'status': 'searching',
  'packageCode': 'p60',
  'durationMin': 60,
  'photos': 30,
  'genre': 'portrait',
  'note': '',
  'meetPoint': {'lat': 10.77, 'lng': 106.69, 'name': 'Tao Đàn'},
  'areaLabel': 'Quận 1',
  'amountVnd': 690000,
  'earningVnd': 690000,
  'platformFeeBp': 0,
  'arrivedCancelPhotographerPercent': 50,
  'paid': false,
  'committed': false,
  'round': 1,
  'invitedTotal': 0,
  'roundsWithInvites': 0,
  'candidates': <Object?>[],
  'offers': <Object?>[],
  'pendingInviteIds': <Object?>[],
  'roundEnded': false,
};

class _Watch {
  _Watch(this.name, this.topic, this.listen, this.route);

  final String name;
  final String topic;
  final Stream<Object?> Function(HttpInstantRepository) listen;
  final String route;
}

final _watchers = <_Watch>[
  _Watch(
    'watchRequest',
    InstantTopics.request('req1'),
    (r) => r.watchRequest('req1'),
    'GET /v1/instant/requests/req1',
  ),
  _Watch(
    'watchTrack',
    InstantTopics.track('req1'),
    (r) => r.watchTrack('req1'),
    'GET /v1/instant/requests/req1/track',
  ),
  _Watch(
    'watchPendingOffers',
    InstantTopics.user('u1'),
    (r) => r.watchPendingOffers(),
    'GET /v1/instant/offers',
  ),
  _Watch(
    'watchPresence',
    InstantTopics.user('u1'),
    (r) => r.watchPresence(),
    'GET /v1/instant/presence',
  ),
];

/// Every watched route answers 200 with an empty-ish body; the budget is the
/// number of requests, not what they parse to.
MockApi _mock(_Watch w) => MockApi({
  w.route: (_) => (
    200,
    switch (w.name) {
      'watchRequest' => _requestJson(),
      'watchPresence' => {'presence': null},
      _ => <String, Object?>{},
    },
  ),
  'GET /v1/instant/offers': (_) => (200, {'items': <Object?>[]}),
});

void _drive(FakeAsync async, Duration d) {
  async.elapse(d);
  async.flushMicrotasks();
}

void main() {
  group('no polling: realtime-backed watchers', () {
    for (final w in _watchers) {
      group(w.name, () {
        test('one GET on listen, none over 15 minutes without an event', () {
          fakeAsync((async) {
            final channel = FakeRealtimeChannel();
            final mock = _mock(w);
            final repo = HttpInstantRepository(
              api: mock.api(),
              uid: 'u1',
              channel: channel,
            );
            final sub = w.listen(repo).listen((_) {});
            _drive(async, const Duration(seconds: 1));
            expect(
              mock.calls.where((c) => c == w.route),
              hasLength(1),
              reason: 'exactly one initial read on listen',
            );

            _drive(async, const Duration(minutes: 15));
            expect(
              mock.calls.where((c) => c == w.route),
              hasLength(1),
              reason: 'polling is forbidden: a quiet channel means no fetch',
            );
            sub.cancel();
          });
        });

        test(
          'one channel event gives exactly one refetch after the debounce',
          () {
            fakeAsync((async) {
              final channel = FakeRealtimeChannel();
              final mock = _mock(w);
              final repo = HttpInstantRepository(
                api: mock.api(),
                uid: 'u1',
                channel: channel,
              );
              final sub = w.listen(repo).listen((_) {});
              _drive(async, const Duration(seconds: 1));

              channel.emit(ChangeEvent(topic: w.topic, kind: 'updated'));
              _drive(async, _debounce - const Duration(milliseconds: 50));
              expect(
                mock.calls.where((c) => c == w.route),
                hasLength(1),
                reason: 'the refetch waits for the debounce',
              );
              _drive(async, const Duration(seconds: 1));
              expect(mock.calls.where((c) => c == w.route), hasLength(2));
              sub.cancel();
            });
          },
        );

        test(
          'a burst of 10 events costs at most $_burstFetchBudget refetches',
          () {
            fakeAsync((async) {
              final channel = FakeRealtimeChannel();
              final mock = _mock(w);
              final repo = HttpInstantRepository(
                api: mock.api(),
                uid: 'u1',
                channel: channel,
              );
              final sub = w.listen(repo).listen((_) {});
              _drive(async, const Duration(seconds: 1));

              for (var i = 0; i < 10; i++) {
                channel.emit(ChangeEvent(topic: w.topic, kind: 'updated'));
                _drive(async, const Duration(milliseconds: 20));
              }
              _drive(async, const Duration(seconds: 5));
              expect(
                mock.calls.where((c) => c == w.route).length - 1,
                lessThanOrEqualTo(_burstFetchBudget),
                reason: 'events are debounced, never one fetch per event',
              );
              sub.cancel();
            });
          },
        );

        test('cancelling leaves no listener on the channel and no timer', () {
          fakeAsync((async) {
            final channel = FakeRealtimeChannel();
            final mock = _mock(w);
            final repo = HttpInstantRepository(
              api: mock.api(),
              uid: 'u1',
              channel: channel,
            );
            final sub = w.listen(repo).listen((_) {});
            _drive(async, const Duration(seconds: 1));
            expect(channel.listenersFor(w.topic), 1);

            // An event pending in the debounce must die with the subscription.
            channel.emit(ChangeEvent(topic: w.topic, kind: 'updated'));
            sub.cancel();
            _drive(async, const Duration(seconds: 1));
            expect(channel.hasAnyListeners, isFalse);
            expect(channel.listenersFor(w.topic), 0);
            _drive(async, const Duration(minutes: 5));
            expect(
              mock.calls.where((c) => c == w.route),
              hasLength(1),
              reason: 'nothing fetches after cancel',
            );
            expect(async.pendingTimers, isEmpty);
          });
        });
      });
    }
  });

  group('RouteTracker cadence (en route)', () {
    test('sampling gap clears the server limit of 1 fix per 5 s', () {
      // The server answers 429 beyond one per 5 s; the app samples every
      // 16 s (the rules' 15 s floor plus 1 s jitter), so even two writes in a
      // row never come near it.
      expect(kTrackMinGap, greaterThanOrEqualTo(_serverTrackLimit));
      expect(kTrackMinGap, greaterThanOrEqualTo(const Duration(seconds: 15)));
    });

    test('standing still for 30 minutes writes at most one fix per 60 s', () {
      fakeAsync((async) {
        final start = DateTime.utc(2026, 12, 1, 2);
        final clock = async.getClock(start);
        final repo = FakeInstantRepository();
        final location = FakeLocationRepository(
          status: LocationPermissionStatus.granted,
          position: taoDan,
        );
        final tracker = RouteTracker(
          location: location,
          repo: repo,
          requestId: 'req1',
          now: () => clock.now(),
        )..start();
        _drive(async, const Duration(minutes: 30));
        tracker.stop();

        final writes = repo.callsOf('shareTrack').length;
        final cap =
            const Duration(minutes: 30).inSeconds ~/
                _trackMaxSilence.inSeconds +
            1;
        expect(
          writes,
          lessThanOrEqualTo(cap),
          reason: 'standing still: first fix + one per max-silence only',
        );
        expect(
          location.fixCalls,
          lessThanOrEqualTo(
            const Duration(minutes: 30).inSeconds ~/ kTrackMinGap.inSeconds + 1,
          ),
          reason: 'sampling is one low-power fix per kTrackMinGap',
        );
      });
    });

    test('moving steadily never writes more than once per sample interval', () {
      fakeAsync((async) {
        final start = DateTime.utc(2026, 12, 1, 2);
        final clock = async.getClock(start);
        final repo = FakeInstantRepository();
        final location = FakeLocationRepository(
          status: LocationPermissionStatus.granted,
          position: taoDan,
        );
        final tracker = RouteTracker(
          location: location,
          repo: repo,
          requestId: 'req1',
          now: () => clock.now(),
        )..start();
        const total = Duration(minutes: 10);
        var lat = taoDan.lat;
        // About 200 m every 4 s: far above the 25 m move threshold, and a
        // sample every 4 s of fake time would tempt a write each time.
        for (var t = 0; t < total.inSeconds; t += 4) {
          lat += 200 / 111195.0;
          location.position = (lat: lat, lng: taoDan.lng);
          _drive(async, const Duration(seconds: 4));
        }
        tracker.stop();

        final writes = repo.callsOf('shareTrack').length;
        expect(
          writes,
          lessThanOrEqualTo(total.inSeconds ~/ kTrackMinGap.inSeconds + 1),
          reason: 'at most one write per sample interval while moving',
        );
        expect(
          writes,
          greaterThan(total.inSeconds ~/ 60),
          reason: 'it does track',
        );
      });
    });

    test(
      'stop() ends the periodic timer (arrival: the listener goes quiet)',
      () {
        fakeAsync((async) {
          final clock = async.getClock(DateTime.utc(2026, 12, 1, 2));
          final repo = FakeInstantRepository();
          final location = FakeLocationRepository(
            status: LocationPermissionStatus.granted,
            position: taoDan,
          );
          final tracker = RouteTracker(
            location: location,
            repo: repo,
            requestId: 'req1',
            now: () => clock.now(),
          )..start();
          _drive(async, const Duration(minutes: 2));
          tracker.stop();
          final fixes = location.fixCalls;
          final writes = repo.callsOf('shareTrack').length;
          _drive(async, const Duration(minutes: 30));
          expect(location.fixCalls, fixes);
          expect(repo.callsOf('shareTrack').length, writes);
          expect(async.pendingTimers, isEmpty);
        });
      },
    );
  });

  group('LiveShutterHeartbeat budget (available)', () {
    Future<InstantWorld> pump(WidgetTester tester) async {
      final clock = InstantClock();
      final repo = FakeInstantRepository(
        presence: presenceOf(
          online: true,
          heartbeatAt: clock.now.subtract(const Duration(minutes: 10)),
        ),
      );
      final world = InstantWorld(repo: repo, clock: clock);
      world.location.position = taoDan;
      await tester.pumpWidget(
        ProviderScope(
          overrides: world.overrides,
          child: const LiveShutterHeartbeat(child: SizedBox()),
        ),
      );
      await tester.pump();
      return world;
    }

    testWidgets('standing still for 1 hour writes at most 12 + 1 times', (
      tester,
    ) async {
      final w = await pump(tester);
      await w.wait(tester, const Duration(hours: 1));
      final writes = w.repo.callsOf('heartbeat').length;
      expect(
        writes,
        lessThanOrEqualTo(
          const Duration(hours: 1).inMinutes ~/ _heartbeatMaxSilence.inMinutes +
              1,
        ),
        reason: 'one write on resume, then one per 5-minute max silence',
      );
      expect(
        writes,
        greaterThanOrEqualTo(12),
        reason: 'but it must not go dark',
      );
      await tester.pumpWidget(const SizedBox());
      await w.repo.dispose();
    });

    testWidgets('in the background: no fix, no write; resume samples again', (
      tester,
    ) async {
      final w = await pump(tester);
      final binding = tester.binding;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final writes = w.repo.callsOf('heartbeat').length;
      final fixes = w.location.fixCalls;

      await w.wait(tester, const Duration(hours: 1));
      expect(
        w.repo.callsOf('heartbeat').length,
        writes,
        reason: 'no write while backgrounded',
      );
      expect(
        w.location.fixCalls,
        fixes,
        reason: 'no GPS sample (and so no periodic timer) in the background',
      );

      binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(w.location.fixCalls, fixes + 1, reason: 'resume samples at once');
      expect(w.repo.callsOf('heartbeat').length, writes + 1);
      await tester.pumpWidget(const SizedBox());
      await w.repo.dispose();
    });
  });

  group('position request bodies (radio payload)', () {
    test('shareTrack body is within $_positionBodyBudgetBytes bytes', () async {
      final mock = MockApi({
        'PUT /v1/instant/requests/req1/track': (_) => (200, {}),
      });
      await HttpInstantRepository(
        api: mock.api(),
        uid: 'u1',
        channel: null,
      ).shareTrack(
        'req1',
        lat: 10.774512345678,
        lng: 106.691812345678,
        accuracyM: 35.123456,
        heading: 271.123456,
      );
      final bytes = utf8.encode(mock.requests.single.body).length;
      expect(
        bytes,
        lessThanOrEqualTo(_positionBodyBudgetBytes),
        reason: 'shareTrack body is $bytes B: ${mock.requests.single.body}',
      );
    });

    test('heartbeat body is within $_positionBodyBudgetBytes bytes', () async {
      final mock = MockApi({
        'PUT /v1/instant/presence/heartbeat': (_) => (200, {}),
      });
      await HttpInstantRepository(
        api: mock.api(),
        uid: 'u1',
        channel: null,
      ).heartbeat(
        lat: 10.774512345678,
        lng: 106.691812345678,
        accuracyM: 35.123456,
      );
      final bytes = utf8.encode(mock.requests.single.body).length;
      expect(
        bytes,
        lessThanOrEqualTo(_positionBodyBudgetBytes),
        reason: 'heartbeat body is $bytes B: ${mock.requests.single.body}',
      );
    });
  });
}
