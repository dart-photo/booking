// lib/features/instant_work/presence_policy.dart
//
// The rules of the photographer's position (be#193): which [FixMode] applies
// and which fix is worth sending. Pure, no I/O.
import 'package:photobooking/data/location/fix_source.dart';

const _farM = 3000.0;
const _midM = 1000.0;

/// How far past a mark the photographer goes before the mode relaxes again.
const _routeSlackM = 200.0;

const _waitMoveM = 300.0;

/// Fixes in a row without moving that end [FixMode.waitMoving].
const _stillFixes = 2;

/// The server refuses two heartbeats within 60 s, and two track points within
/// 15 s; one more second covers the clock jitter.
const kHeartbeatMinGap = Duration(seconds: 61);
const kTrackMinGap = Duration(seconds: 16);

const _waitMaxSilence = Duration(minutes: 15);
const _routeMaxSilence = Duration(seconds: 60);

/// The mode on the way: nearer at once past a mark, farther only 200 m
/// beyond it. A [current] that is no route mode counts as none.
FixMode routeMode({required FixMode? current, required double metersToMeet}) {
  final mode = _routeAt(metersToMeet);
  if (current == null || !current.isRoute || mode.index >= current.index) {
    return mode;
  }
  final relaxed = _routeAt(metersToMeet - _routeSlackM);
  return relaxed.index < current.index ? relaxed : current;
}

FixMode _routeAt(double m) => switch (m) {
  > _farM => FixMode.routeFar,
  > _midM => FixMode.routeMid,
  _ => FixMode.routeNear,
};

/// The mode while waiting. [movedM] is measured from where the photographer
/// stood still, or from the previous fix while moving; [stillCount] is how
/// many fixes in a row did not move.
FixMode waitMode({
  required FixMode current,
  required double movedM,
  required int stillCount,
}) {
  if (movedM > _waitMoveM) return FixMode.waitMoving;
  if (current == FixMode.waitMoving && stillCount < _stillFixes) {
    return FixMode.waitMoving;
  }
  return FixMode.waitStill;
}

/// Whether a fix [movedM] from the last sent one, [sinceSent] after it, is
/// sent. A negative [sinceSent] (the clock was set back) counts as long ago.
bool shouldSend({
  required FixMode mode,
  required double movedM,
  required Duration sinceSent,
}) {
  final maxSilence = mode.isRoute ? _routeMaxSilence : _waitMaxSilence;
  if (sinceSent.isNegative || sinceSent >= maxSilence) return true;
  return switch (mode) {
    FixMode.waitStill => false,
    FixMode.waitMoving => movedM > _waitMoveM && sinceSent >= kHeartbeatMinGap,
    FixMode.routeFar => movedM >= 100 && sinceSent >= kTrackMinGap,
    FixMode.routeMid => movedM >= 50 && sinceSent >= kTrackMinGap,
    FixMode.routeNear => movedM >= 25 && sinceSent >= kTrackMinGap,
  };
}
