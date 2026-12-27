// lib/features/viewpoints/nav/nav_guide.dart
//
// How to walk from where the user stands to a spot or a viewpoint. The app has
// no street routing: it follows the spot's own walking path when one leads to
// the viewpoint, else it only knows the straight line.
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/track/walk_detect.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

/// This close to the path counts as walking on it.
const kNavOnPathM = 40.0;

/// This close to a viewpoint is there.
const kNavArriveM = 20.0;

/// Farther than this is no walk: Google Maps gets there better.
const kNavFarM = 2000.0;

/// On the path the direction is that of a point this far ahead, so a small GPS
/// error does not turn the arrow around.
const _lookAheadM = 15.0;

/// Where the user is guided to.
@immutable
sealed class NavTarget {
  const NavTarget();

  MapPoint get at;
  String get name;
}

/// The whole photo spot. [borders] are its open rings, none when unknown.
final class SpotNavTarget extends NavTarget {
  const SpotNavTarget(this.spot, {this.borders = const []});

  final Spot spot;
  final List<List<MapPoint>> borders;

  @override
  MapPoint get at => MapPoint(lat: spot.lat, lng: spot.lng);

  @override
  String get name => spot.name;
}

/// One viewpoint, along [path] when the spot has one leading to it.
final class ViewpointNavTarget extends NavTarget {
  const ViewpointNavTarget(this.viewpoint, {this.path});

  final PublicViewpoint viewpoint;
  final SpotPath? path;

  @override
  MapPoint get at => viewpoint.point;

  @override
  String get name => viewpoint.name;
}

@immutable
class NavGuide {
  const NavGuide({
    required this.remainingM,
    required this.bearingDeg,
    required this.onPath,
    required this.arrived,
    required this.approach,
    required this.ahead,
  });

  final double remainingM;

  /// The way to walk now, degrees from north.
  final double bearingDeg;
  final bool onPath;
  final bool arrived;

  /// Drawn dashed: from the user to the path, or straight to the target.
  final List<MapPoint> approach;

  /// The rest of the path; empty when the guide is the straight line.
  final List<MapPoint> ahead;

  @override
  String toString() => 'NavGuide(<redacted>)';
}

NavGuide navGuide({required MapPoint me, required NavTarget target}) {
  final straightM = distanceM(me, target.at);
  final arrived = switch (target) {
    ViewpointNavTarget() => straightM <= kNavArriveM,
    SpotNavTarget(:final spot, :final borders) => WalkZone(
      center: target.at,
      radiusM: spot.radiusM.toDouble(),
      borders: [
        for (final ring in borders)
          if (ring.length >= 3) ring,
      ],
    ).holds(me, slackM: 0),
  };
  final line = target is ViewpointNavTarget ? target.path?.line : null;
  if (line != null && line.length >= 2) {
    final near = _nearestOn(line, me);
    // The target itself is nearer than its path: no detour to the path.
    if (near.distanceM < straightM) {
      final ahead = [near.at, ...line.skip(near.segment + 1)];
      // The end of a path may lie a few metres before the viewpoint.
      final toWalk = _lengthM([...ahead, target.at]);
      final onPath = near.distanceM <= kNavOnPathM;
      return NavGuide(
        remainingM: near.distanceM + toWalk,
        bearingDeg: bearingDeg(
          me,
          onPath ? _along([...ahead, target.at], _lookAheadM) : near.at,
        ),
        onPath: onPath,
        arrived: arrived,
        approach: [me, near.at],
        ahead: ahead,
      );
    }
  }
  return NavGuide(
    remainingM: straightM,
    bearingDeg: bearingDeg(me, target.at),
    onPath: false,
    arrived: arrived,
    approach: [me, target.at],
    ahead: const [],
  );
}

/// The compass direction from [from] to [to], 0 (north) up to 360.
double bearingDeg(MapPoint from, MapPoint to) {
  double rad(double d) => d * math.pi / 180;
  final dLng = rad(to.lng - from.lng);
  final lat1 = rad(from.lat), lat2 = rad(to.lat);
  final deg =
      math.atan2(
        math.sin(dLng) * math.cos(lat2),
        math.cos(lat1) * math.sin(lat2) -
            math.sin(lat1) * math.cos(lat2) * math.cos(dLng),
      ) *
      180 /
      math.pi;
  return (deg + 360) % 360;
}

double _lengthM(List<MapPoint> line) {
  var sum = 0.0;
  for (var i = 1; i < line.length; i++) {
    sum += distanceM(line[i - 1], line[i]);
  }
  return sum;
}

/// The point [m] metres along [line], or its end.
MapPoint _along(List<MapPoint> line, double m) {
  var left = m;
  for (var i = 1; i < line.length; i++) {
    final a = line[i - 1], b = line[i];
    final step = distanceM(a, b);
    if (step >= left && step > 0) return _between(a, b, left / step);
    left -= step;
  }
  return line.last;
}

MapPoint _between(MapPoint a, MapPoint b, double k) => MapPoint(
  lat: a.lat + (b.lat - a.lat) * k,
  lng: a.lng + (b.lng - a.lng) * k,
);

/// The point of [line] nearest to [p]; [segment] is the index of the point
/// before it.
({MapPoint at, int segment, double distanceM}) _nearestOn(
  List<MapPoint> line,
  MapPoint p,
) {
  // Degrees seen from [p], longitudes shrunk to the size of latitudes: flat
  // enough at the size of a spot.
  final cos = math.cos(p.lat * math.pi / 180);
  ({MapPoint at, int segment, double distanceM})? best;
  for (var i = 0; i < line.length - 1; i++) {
    final a = line[i], b = line[i + 1];
    final ax = (a.lng - p.lng) * cos, ay = a.lat - p.lat;
    final dx = (b.lng - a.lng) * cos, dy = b.lat - a.lat;
    final len2 = dx * dx + dy * dy;
    final k = len2 == 0
        ? 0.0
        : (-(ax * dx + ay * dy) / len2).clamp(0.0, 1.0).toDouble();
    final at = _between(a, b, k);
    final d = distanceM(p, at);
    if (best == null || d < best.distanceM) {
      best = (at: at, segment: i, distanceM: d);
    }
  }
  return best!;
}
