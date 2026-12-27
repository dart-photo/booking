// test/data/spot_walks/track/walk_path.dart
import 'dart:math' as math;

import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';

final walkStart = DateTime.utc(2026, 12, 27, 3);
const origin = MapPoint(lat: 10.77, lng: 106.69);

/// The place [east] and [north] metres from [from].
MapPoint metres(double east, double north, {MapPoint from = origin}) =>
    MapPoint(
      lat: from.lat + north / GeoBounds.metersPerDegree,
      lng:
          from.lng +
          east / GeoBounds.metersPerDegree / math.cos(from.lat * math.pi / 180),
    );

WalkPoint pointAt(MapPoint p, int t, {double acc = 8, bool mock = false}) =>
    WalkPoint(lat: p.lat, lng: p.lng, acc: acc, t: t, mock: mock);

/// Builds a path leg by leg, a fix every [every].
class PathBuilder {
  PathBuilder(this._at, {this.every = const Duration(seconds: 5)}) {
    points.add(pointAt(_at, 0));
  }

  final Duration every;
  final points = <WalkPoint>[];
  final breaks = <int>{};
  MapPoint _at;

  int get t => points.last.t;

  /// Goes straight to [to].
  void walk(MapPoint to, {double kmh = 4}) {
    final from = _at;
    final ms = distanceM(from, to) / (kmh / 3.6) * 1000;
    final steps = math.max(1, (ms / every.inMilliseconds).round());
    final t0 = t;
    for (var i = 1; i <= steps; i++) {
      final k = i / steps;
      points.add(
        pointAt(
          MapPoint(
            lat: from.lat + (to.lat - from.lat) * k,
            lng: from.lng + (to.lng - from.lng) * k,
          ),
          t0 + (ms * k).round(),
        ),
      );
    }
    _at = to;
  }

  /// Goes around a circle of [lengthM] metres that starts and ends here.
  void loop(double lengthM, {double kmh = 4}) {
    final r = lengthM / 2 / math.pi;
    final start = _at;
    const sides = 36;
    for (var i = 1; i <= sides; i++) {
      final a = 2 * math.pi * i / sides;
      walk(
        metres(r * (1 - math.cos(a)), r * math.sin(a), from: start),
        kmh: kmh,
      );
    }
  }

  void wait(Duration d) => points.add(pointAt(_at, t + d.inMilliseconds));

  WalkTrack build() =>
      WalkTrack(startedAt: walkStart, points: points, breaks: breaks);
}
