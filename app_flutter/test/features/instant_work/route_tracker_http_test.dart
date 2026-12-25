import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/instant/http_instant_repository.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/features/instant_work/live_shutter_heartbeat.dart';
import 'package:photobooking/features/instant_work/route_tracker.dart';

import '../../data/http/mock_api.dart';
import '../../support/instant_work_world.dart';

/// Degrees of latitude per metre (about).
const _degPerM = 1 / 111195.0;

class _FakeTimer implements Timer {
  bool cancelled = false;
  @override
  void cancel() => cancelled = true;
  @override
  bool get isActive => !cancelled;
  @override
  int get tick => 0;
}

/// The unchanged tracker and heartbeat behaviour, now over the HTTP adapter:
/// the server's own rate limits (15 s per track point, 60 s per heartbeat)
/// are never hit by a well-behaved client.
void main() {
  test('a tracker session sends at most 4 track writes a minute and stops at arrive', () async {
    final mock = MockApi({
      'PUT /v1/instant/requests/req1/track': (_) => (200, <String, Object?>{}),
    });
    final repo = HttpInstantRepository(
      api: mock.api(),
      uid: 'u1',
      channel: FakeRealtimeChannel(),
    );
    final location = FakeLocationRepository(
      status: LocationPermissionStatus.granted,
      position: taoDan,
    );
    var now = instantNow;
    void Function()? onTick;
    _FakeTimer? timer;
    final tracker = RouteTracker(
      location: location,
      repo: repo,
      requestId: 'req1',
      now: () => now,
      timer: (every, tick) {
        onTick = tick;
        return timer = _FakeTimer();
      },
    );
    final writeTimes = <DateTime>[];
    Future<void> step(Duration d, double metresNorth) async {
      now = now.add(d);
      location.position = (
        lat: taoDan.lat + metresNorth * _degPerM,
        lng: taoDan.lng,
      );
      final before = mock.requests.length;
      onTick!();
      await pumpEventQueue();
      if (mock.requests.length > before) writeTimes.add(now);
    }

    tracker.start();
    await pumpEventQueue();
    writeTimes.add(now);
    // Six minutes of a steady walk: a fix every 16 s, 30 m further each time.
    for (var i = 1; i <= 22; i++) {
      await step(const Duration(seconds: 16), 30.0 * i);
    }
    // Never more than 4 in any 60 s window, and the gap is the 16 s floor.
    for (var i = 0; i < writeTimes.length; i++) {
      final inWindow = writeTimes
          .where(
            (t) =>
                !t.isBefore(writeTimes[i]) &&
                t.isBefore(writeTimes[i].add(const Duration(seconds: 60))),
          )
          .length;
      expect(inWindow, lessThanOrEqualTo(4), reason: 'window at $i');
      if (i > 0) {
        expect(
          writeTimes[i].difference(writeTimes[i - 1]),
          greaterThanOrEqualTo(kTrackMinGap),
        );
      }
    }
    expect(mock.requests, hasLength(writeTimes.length));
    expect(mock.requests.first.method, 'PUT');

    // Arrive: the screen stops the tracker; nothing more is sent.
    tracker.stop();
    expect(timer!.cancelled, isTrue);
    final sent = mock.requests.length;
    await step(const Duration(seconds: 60), 900);
    expect(mock.requests.length, sent);
  });

  test('a not_eligible answer to a track write skips the sample, no error', () async {
    final mock = MockApi({
      'PUT /v1/instant/requests/req1/track': (_) =>
          (409, apiError('not_eligible')),
    });
    final repo = HttpInstantRepository(
      api: mock.api(),
      uid: 'u1',
      channel: FakeRealtimeChannel(),
    );
    await repo.shareTrack('req1', lat: 10, lng: 106, accuracyM: 5);
    expect(mock.requests, hasLength(1));
  });

  testWidgets('the heartbeat widget sends one write a minute at most, and a still phone waits 5 minutes', (tester) async {
    final channel = FakeRealtimeChannel();
    final clock = InstantClock();
    final heartbeatAt = clock.now
        .subtract(const Duration(minutes: 10))
        .toIso8601String();
    final mock = MockApi({
      'GET /v1/instant/presence': (_) => (
        200,
        {
          'presence': {
            'online': true,
            'helpReady': false,
            'priceListVersion': 1,
            'heartbeatAt': heartbeatAt,
            'activeRequestId': null,
          },
        },
      ),
      'PUT /v1/instant/presence/heartbeat': (_) => (200, <String, Object?>{}),
    });
    final repo = HttpInstantRepository(
      api: mock.api(),
      uid: 'u1',
      channel: channel,
    );
    final world = InstantWorld(clock: clock, repository: repo);
    world.location.position = taoDan;
    int writes() =>
        mock.requests.where((r) => r.url.path.endsWith('/heartbeat')).length;

    await tester.pumpWidget(
      ProviderScope(
        overrides: world.overrides,
        child: const LiveShutterHeartbeat(child: SizedBox()),
      ),
    );
    await tester.pump();
    await tester.pump();
    // Opening the app with Live Shutter on is a resume: one write at once.
    expect(writes(), 1);
    expect(mock.requests.last.method, 'PUT');

    // A 350 m move every minute: one write per minute, never more.
    for (var i = 1; i <= 3; i++) {
      world.location.position = i.isOdd ? taoDanNorth : taoDan;
      await world.wait(tester, const Duration(minutes: 1));
      await tester.pump();
      expect(writes(), 1 + i);
    }

    // Standing still: nothing for 4 minutes, one write at 5 minutes.
    await world.wait(tester, const Duration(minutes: 4));
    expect(writes(), 4);
    await world.wait(tester, const Duration(minutes: 1));
    await tester.pump();
    expect(writes(), 5);

    await tester.pumpWidget(const SizedBox());
  });
}
