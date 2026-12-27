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
//    or every 15 minutes, never in the background unless the server allows it;
//  * the position bodies stay small (radio time on 3G/4G).
import 'dart:async';
import 'dart:convert';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override, ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/instant/http_instant_repository.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_topics.dart';
import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/data/location/foreground_fix_source.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/features/instant/meet_controller.dart';
import 'package:photobooking/features/instant_work/instant_job_controller.dart';
import 'package:photobooking/features/instant_work/presence_policy.dart';
import 'package:photobooking/features/instant_work/presence_tracker.dart';

import '../data/http/mock_api.dart';
import '../support/fake_instant_repository.dart';
import '../support/fake_walk_collector.dart';
import '../support/instant_work_world.dart';

// ---- budgets ------------------------------------------------------------------

/// The server refuses more than one track fix per 5 s (429); the app must be
/// well above that so a buggy client cannot drain battery or quota.
const _serverTrackLimit = Duration(seconds: 5);

/// A burst of realtime events collapses into at most this many refetches
/// (one in flight + one trailing).
const _burstFetchBudget = 2;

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

void _lifecycle(List<AppLifecycleState> states) {
  final binding = TestWidgetsFlutterBinding.instance;
  states.forEach(binding.handleAppLifecycleStateChanged);
}

void _background() => _lifecycle(const [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
]);

void _front() {
  if (TestWidgetsFlutterBinding.instance.lifecycleState !=
      AppLifecycleState.paused) {
    return;
  }
  _lifecycle(const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);
}

/// "Now" that moves with the fake timers.
class _FakeAsyncClock extends InstantClock {
  _FakeAsyncClock(this._read);

  final DateTime Function() _read;

  @override
  DateTime get now => _read();
}

/// The tracker with the source it really uses while the flag is off.
class _Tracking {
  _Tracking(
    FakeAsync async,
    LiveShutterState presence, {
    InstantRequest? job,
    List<Override> extra = const [],
  }) {
    final clock = async.getClock(instantNow);
    repo.emitPresence(presence);
    if (job != null) repo.emitRequest(job.id, job);
    container = ProviderContainer(
      overrides: InstantWorld(
        repo: repo,
        location: location,
        clock: _FakeAsyncClock(clock.now),
        extra: extra,
      ).overrides,
    );
    container.listen(presenceTrackerProvider, (_, _) {});
    async.flushMicrotasks();
  }

  _Tracking.enRoute(FakeAsync async, {List<Override> extra = const []})
    : this(
        async,
        presenceOf(online: true, activeRequestId: 'req1'),
        job: jobRequestOf('req1'),
        extra: extra,
      );

  final repo = FakeInstantRepository();
  final location = FakeLocationRepository(
    status: LocationPermissionStatus.granted,
    position: taoDan,
  );
  late final ProviderContainer container;

  int get heartbeats => repo.callsOf('heartbeat').length;
  int get tracks => repo.callsOf('shareTrack').length;

  void dispose() => container.dispose();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  group('PresenceTracker budget', () {
    test('the cadence clears the limits of the server', () {
      // 429 beyond one track point per 5 s, refused within 15 s; a heartbeat
      // is refused within 60 s.
      for (final mode in FixMode.values) {
        final floor = mode.isRoute
            ? const Duration(seconds: 15)
            : const Duration(seconds: 60);
        expect(foregroundCadence(mode), greaterThan(floor), reason: '$mode');
        expect(foregroundCadence(mode), greaterThan(_serverTrackLimit));
      }
    });

    test('waiting and standing still for 1 hour sends at most 5 times', () {
      fakeAsync((async) {
        final rig = _Tracking(async, presenceOf(online: true));
        _drive(async, const Duration(hours: 1));
        expect(rig.heartbeats, lessThanOrEqualTo(5));
        // The server drops a presence after 30 minutes: it must not go dark.
        expect(rig.heartbeats, greaterThanOrEqualTo(3));
        expect(rig.location.fixCalls, lessThanOrEqualTo(31));
        expect(rig.location.highAccuracyFixCalls, 0);
        rig.dispose();
      });
    });

    test('en route and standing still for 30 minutes sends at most 31', () {
      fakeAsync((async) {
        final rig = _Tracking.enRoute(async);
        _drive(async, const Duration(minutes: 30));
        expect(rig.tracks, lessThanOrEqualTo(31));
        expect(rig.tracks, greaterThan(15), reason: 'it does track');
        expect(rig.heartbeats, 0);
        expect(
          rig.location.fixCalls,
          lessThanOrEqualTo(30 * 60 ~/ kTrackMinGap.inSeconds + 1),
        );
        expect(rig.location.highAccuracyFixCalls, 0);
        rig.dispose();
      });
    });

    test('moving steadily never sends more than once per 16 s', () {
      fakeAsync((async) {
        final rig = _Tracking.enRoute(async);
        var lat = taoDan.lat;
        // About 200 m every 4 s, far above every distance threshold.
        for (var t = 0; t < 600; t += 4) {
          lat += 200 / 111195.0;
          rig.location.position = (lat: lat, lng: taoDan.lng);
          _drive(async, const Duration(seconds: 4));
        }
        expect(
          rig.tracks,
          lessThanOrEqualTo(600 ~/ kTrackMinGap.inSeconds + 1),
        );
        expect(rig.tracks, greaterThan(20), reason: 'it does track');
        rig.dispose();
      });
    });

    test('after stop: 30 minutes without a fix, a send or a timer', () {
      fakeAsync((async) {
        final rig = _Tracking.enRoute(async);
        _drive(async, const Duration(minutes: 2));
        rig.repo.emitRequest(
          'req1',
          jobRequestOf('req1', status: InstantStatus.arrived),
        );
        async.flushMicrotasks();
        final fixes = rig.location.fixCalls;
        final tracks = rig.tracks;
        expect(async.pendingTimers, isEmpty);
        _drive(async, const Duration(minutes: 30));
        expect(rig.location.fixCalls, fixes);
        expect(rig.tracks, tracks);
        expect(rig.heartbeats, 0);
        rig.dispose();
      });
    });

    test('flag off, app in the background: no fix, no send, no timer', () {
      fakeAsync((async) {
        final rig = _Tracking(async, presenceOf(online: true));
        _drive(async, const Duration(minutes: 3));
        final fixes = rig.location.fixCalls;
        final sent = rig.heartbeats;
        _background();
        addTearDown(_front);
        expect(async.pendingTimers, isEmpty);
        _drive(async, const Duration(hours: 1));
        expect(rig.location.fixCalls, fixes);
        expect(rig.heartbeats, sent);

        _front();
        _drive(async, const Duration(seconds: 1));
        expect(rig.location.fixCalls, fixes + 1, reason: 'one fix at once');
        expect(rig.heartbeats, sent + 1);
        rig.dispose();
      });
    });
  });

  group('keeping the walk costs no position request (be#226)', () {
    ({int watches, int fixes, int sent, int kept}) run(
      Duration d,
      ProviderListenable<Object?> controller, {
      required bool keeping,
      bool stream = false,
    }) => fakeAsync((async) {
      final walks = FakeWalks(allowed: keeping);
      final rig = _Tracking.enRoute(async, extra: walks.overrides);
      rig.container.listen(controller, (_, _) {});
      for (var s = 0; s < d.inSeconds; s += 5) {
        if (stream) {
          rig.location.emit(
            LocationFix(lat: taoDan.lat, lng: taoDan.lng, accuracyM: 5),
          );
        }
        _drive(async, const Duration(seconds: 5));
      }
      final result = (
        watches: rig.location.watchCalls,
        fixes: rig.location.fixCalls,
        sent: rig.repo.callsOf('shareMeetPoint').length + rig.tracks,
        kept: walks.collector.feeds.expand((f) => f.fixes).length,
      );
      rig.dispose();
      return result;
    });

    void same(ProviderListenable<Object?> controller, {bool stream = false}) {
      const d = Duration(minutes: 5);
      final off = run(d, controller, keeping: false, stream: stream);
      final on = run(d, controller, keeping: true, stream: stream);
      expect(off.kept, 0);
      expect(on.kept, greaterThan(0));
      expect(on.watches, off.watches);
      expect(on.fixes, off.fixes);
      expect(on.sent, off.sent);
    }

    test('S13.09', () => same(meetControllerProvider('req1'), stream: true));
    test('S14.03', () => same(instantJobControllerProvider('req1')));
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
