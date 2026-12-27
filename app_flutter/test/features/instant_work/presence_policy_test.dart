import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/features/instant_work/presence_policy.dart';

void main() {
  test('routeMode: nearer at once, farther only 200 m past the mark', () {
    const cases = <(FixMode?, double, FixMode)>[
      (null, 3001, FixMode.routeFar),
      (null, 3000, FixMode.routeMid),
      (null, 1000, FixMode.routeNear),
      // Coming from waiting there is no route mode to hold on to.
      (FixMode.waitStill, 3001, FixMode.routeFar),
      (FixMode.routeFar, 2999, FixMode.routeMid),
      (FixMode.routeFar, 500, FixMode.routeNear),
      (FixMode.routeMid, 3150, FixMode.routeMid),
      (FixMode.routeMid, 3201, FixMode.routeFar),
      (FixMode.routeMid, 999, FixMode.routeNear),
      (FixMode.routeNear, 1199, FixMode.routeNear),
      (FixMode.routeNear, 1201, FixMode.routeMid),
      (FixMode.routeNear, 3100, FixMode.routeMid),
      (FixMode.routeNear, 3201, FixMode.routeFar),
    ];
    for (final (current, metres, want) in cases) {
      expect(
        routeMode(current: current, metersToMeet: metres),
        want,
        reason: '$current at $metres m',
      );
    }
  });

  test('waitMode: moving past 300 m, still after two fixes in place', () {
    const cases = <(FixMode, double, int, FixMode)>[
      (FixMode.waitStill, 301, 0, FixMode.waitMoving),
      (FixMode.waitStill, 300, 0, FixMode.waitStill),
      (FixMode.waitMoving, 10, 1, FixMode.waitMoving),
      (FixMode.waitMoving, 10, 2, FixMode.waitStill),
      (FixMode.waitMoving, 301, 0, FixMode.waitMoving),
    ];
    for (final (current, moved, still, want) in cases) {
      expect(
        waitMode(current: current, movedM: moved, stillCount: still),
        want,
        reason: '$current, $moved m, $still still',
      );
    }
  });

  test('shouldSend: distance and silence of each mode', () {
    const cases = <(FixMode, double, int, bool)>[
      (FixMode.waitStill, 0, 899, false),
      (FixMode.waitStill, 0, 900, true),
      (FixMode.waitMoving, 301, 60, false),
      (FixMode.waitMoving, 301, 61, true),
      (FixMode.waitMoving, 299, 899, false),
      (FixMode.waitMoving, 299, 900, true),
      (FixMode.routeFar, 101, 16, true),
      (FixMode.routeFar, 99, 16, false),
      (FixMode.routeMid, 51, 16, true),
      (FixMode.routeMid, 49, 16, false),
      (FixMode.routeNear, 26, 15, false),
      (FixMode.routeNear, 26, 16, true),
      (FixMode.routeNear, 24, 16, false),
      (FixMode.routeNear, 0, 59, false),
      (FixMode.routeNear, 0, 60, true),
    ];
    for (final (mode, moved, seconds, want) in cases) {
      expect(
        shouldSend(
          mode: mode,
          movedM: moved,
          sinceSent: Duration(seconds: seconds),
        ),
        want,
        reason: '$mode, $moved m, $seconds s',
      );
    }
    // The clock was set back: long enough ago.
    expect(
      shouldSend(
        mode: FixMode.waitStill,
        movedM: 0,
        sinceSent: const Duration(seconds: -5),
      ),
      isTrue,
    );
  });
}
