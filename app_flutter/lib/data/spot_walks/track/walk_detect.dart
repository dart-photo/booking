// lib/data/spot_walks/track/walk_detect.dart
//
// When a walk is worth asking the user about. These numbers only decide that;
// whether a walk is good is the server's answer.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';

/// The ground of a photo spot.
@immutable
class WalkZone {
  const WalkZone({
    required this.center,
    required this.radiusM,
    this.borders = const [],
  });

  final MapPoint center;
  final double radiusM;

  /// Open rings. A spot that has them is its borders; the circle, which is
  /// wider, stands in for a spot without.
  final List<List<MapPoint>> borders;

  /// Whether [p] is on this ground or within [slackM] metres of it.
  bool holds(MapPoint p, {double slackM = walkZoneSlackM}) => borders.isEmpty
      ? distanceM(center, p) <= radiusM + slackM
      : borders.any((ring) => _nearRing(ring, p, slackM));

  @override
  String toString() => 'WalkZone(<redacted>)';
}

/// A walk shorter than this is not worth a question.
const walkAskMinM = 200.0;
const walkAskMinTime = Duration(minutes: 5);

/// Faster than this is a ride.
const walkPaceMaxKmh = 10.0;

/// A longer silence between two points ends a stretch of walking.
const walkSilence = Duration(seconds: 60);

/// How far outside a spot still counts as at the spot (GPS error).
const walkZoneSlackM = 50.0;

/// Cut from both ends of a session before proposing a new spot: they may be
/// someone's door.
const walkEdgeTrimM = 100.0;

/// Pace is judged over this much time, so one jumping fix is not a ride.
const _paceWindowMs = 20000;

/// The parts of [t] made on foot, in order.
List<WalkTrack> walkingSegments(WalkTrack t) => [
  for (final run in _walkingRuns(t)) t.pick(run),
];

/// The longest walk of [t] at [target], or null when none is worth asking
/// about. Leaving the spot and coming back is an interruption.
WalkTrack? fillCandidate(WalkTrack t, WalkZone target) => _longest([
  for (final run in _walkingRuns(t))
    t.pick([
      for (final i in run)
        if (target.holds(t.points[i].at)) i,
    ]),
]);

/// The longest walk of [t] that goes around a place rather than through it,
/// or null. A walk mostly inside [exclude] is not a new place.
WalkTrack? newSpotCandidate(WalkTrack t, {WalkZone? exclude}) {
  final cum = t.cumulativeM();
  return _longest([
    for (final run in _walkingRuns(t))
      // The shape is that of the whole walk: without its ends a round walk
      // is an open arc.
      if (_goesAround(t.pick(run)) && !_mostlyIn(exclude, t, run))
        t.pick([
          for (final i in run)
            if (cum[i] >= walkEdgeTrimM && cum[i] <= cum.last - walkEdgeTrimM)
              i,
        ]),
  ]);
}

WalkTrack? _longest(List<WalkTrack> walks) {
  WalkTrack? best;
  var bestM = 0.0;
  for (final walk in walks) {
    final m = walk.lengthM;
    if (m < walkAskMinM || walk.activeTime < walkAskMinTime) continue;
    if (best == null || m > bestM) (best, bestM) = (walk, m);
  }
  return best;
}

/// At least twice as long as the diagonal of its box.
bool _goesAround(WalkTrack walk) {
  final box = GeoBounds.of(walk.points.map((p) => p.at));
  final diagonal = distanceM(
    MapPoint(lat: box.south, lng: box.west),
    MapPoint(lat: box.north, lng: box.east),
  );
  return walk.lengthM >= 2 * diagonal;
}

bool _mostlyIn(WalkZone? zone, WalkTrack t, List<int> run) =>
    zone != null &&
    run.where((i) => zone.holds(t.points[i].at)).length * 2 > run.length;

/// The indices of each stretch of walking (at least two points).
List<List<int>> _walkingRuns(WalkTrack t) {
  final runs = <List<int>>[];
  final p = t.points;
  var start = 0;
  for (var i = 1; i <= p.length; i++) {
    if (i < p.length && p[i].t - p[i - 1].t <= walkSilence.inMilliseconds) {
      continue;
    }
    _addRuns(t, start, i, runs);
    start = i;
  }
  return runs;
}

/// Adds the walking runs of the points [start, end), which have no silence.
void _addRuns(WalkTrack t, int start, int end, List<List<int>> out) {
  final p = t.points;
  // Per step (i - 1 → i): is it fast on its own?
  final fast = [
    for (var i = start + 1; i < end; i++)
      !t.breaks.contains(i) &&
          distanceM(p[i - 1].at, p[i].at) >
              walkPaceMaxKmh / 3600 * (p[i].t - p[i - 1].t),
  ];
  // A ride: half of the time around the step is fast.
  bool riding(int i) {
    final mid = (p[i - 1].t + p[i].t) / 2;
    final from = mid - _paceWindowMs / 2, to = mid + _paceWindowMs / 2;
    var all = 0.0, quick = 0.0;
    void count(int j) {
      if (t.breaks.contains(j)) return;
      final ms =
          math.min(to, p[j].t.toDouble()) -
          math.max(from, p[j - 1].t.toDouble());
      if (ms <= 0) return;
      all += ms;
      if (fast[j - start - 1]) quick += ms;
    }

    for (var j = i; j > start && p[j].t > from; j--) {
      count(j);
    }
    for (var j = i + 1; j < end && p[j - 1].t < to; j++) {
      count(j);
    }
    return quick > 0 && quick * 2 >= all;
  }

  var run = <int>[];
  void close() {
    if (run.length >= 2) out.add(run);
    run = [];
  }

  var before = false;
  for (var i = start; i < end; i++) {
    final after = i + 1 < end && riding(i + 1);
    // A point at either end of a ride belongs to the ride.
    if (before || after) {
      close();
    } else {
      run.add(i);
    }
    before = after;
  }
  close();
}

/// Whether [p] is inside [ring] or within [slackM] metres of its edge.
bool _nearRing(List<MapPoint> ring, MapPoint p, double slackM) {
  if (ring.isEmpty) return false;
  // Metres east and north of [p]: flat enough at the size of a spot.
  final cos = math.cos(p.lat * math.pi / 180);
  final xy = [
    for (final v in ring)
      (
        x: (v.lng - p.lng) * GeoBounds.metersPerDegree * cos,
        y: (v.lat - p.lat) * GeoBounds.metersPerDegree,
      ),
  ];
  var inside = false;
  for (var i = 0, j = xy.length - 1; i < xy.length; j = i++) {
    final a = xy[j], b = xy[i];
    final dx = b.x - a.x, dy = b.y - a.y;
    final len2 = dx * dx + dy * dy;
    final k = len2 == 0 ? 0.0 : (-(a.x * dx + a.y * dy) / len2).clamp(0.0, 1.0);
    final nx = a.x + k * dx, ny = a.y + k * dy;
    if (nx * nx + ny * ny <= slackM * slackM) return true;
    if ((a.y > 0) != (b.y > 0) && a.x - a.y * dx / dy > 0) inside = !inside;
  }
  return inside;
}
