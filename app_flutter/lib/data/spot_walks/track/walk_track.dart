// lib/data/spot_walks/track/walk_track.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/map/geo.dart';

/// A walk keeps a point after this many metres.
const walkMinStepM = 5.0;

/// A recording stops at this many points or this long, whichever is first.
const walkMaxPoints = 5000;
const walkMaxDuration = Duration(hours: 3);

/// How long new points may wait before they are forced onto the disk.
const walkFlushEvery = Duration(seconds: 10);

/// One fix of a walk.
@immutable
class WalkPoint {
  const WalkPoint({
    required this.lat,
    required this.lng,
    required this.acc,
    required this.t,
    this.mock = false,
  });

  factory WalkPoint.fromJson(Map<String, Object?> j) => WalkPoint(
    lat: (j['lat']! as num).toDouble(),
    lng: (j['lng']! as num).toDouble(),
    acc: (j['acc']! as num).toDouble(),
    t: (j['t']! as num).toInt(),
    mock: j['mock'] == true,
  );

  final double lat;
  final double lng;

  /// Horizontal accuracy in metres.
  final double acc;

  /// Milliseconds since the start of the walk.
  final int t;

  /// The phone said the fix comes from a mock location app.
  final bool mock;

  MapPoint get at => MapPoint(lat: lat, lng: lng);

  WalkPoint withT(int t) =>
      WalkPoint(lat: lat, lng: lng, acc: acc, t: t, mock: mock);

  Map<String, Object?> toJson() => {
    'lat': lat,
    'lng': lng,
    'acc': acc,
    't': t,
    if (mock) 'mock': true,
  };

  @override
  bool operator ==(Object other) =>
      other is WalkPoint &&
      other.lat == lat &&
      other.lng == lng &&
      other.acc == acc &&
      other.t == t &&
      other.mock == mock;

  @override
  int get hashCode => Object.hash(lat, lng, acc, t, mock);

  @override
  String toString() => 'WalkPoint(<redacted>)';
}

/// A walk on this phone: points in time order, cut into parts where the
/// recording was interrupted.
@immutable
class WalkTrack {
  const WalkTrack({
    required this.startedAt,
    required this.points,
    this.breaks = const {},
  });

  final DateTime startedAt;
  final List<WalkPoint> points;

  /// The index of the first point of each part after an interruption (never
  /// 0). The way across an interruption is unknown, so it counts for nothing.
  final Set<int> breaks;

  /// Metres walked, without the gaps between parts.
  double get lengthM => points.isEmpty ? 0 : cumulativeM().last;

  /// Time spent recording, without the gaps between parts.
  Duration get activeTime {
    var ms = 0;
    for (var i = 1; i < points.length; i++) {
      if (!breaks.contains(i)) ms += points[i].t - points[i - 1].t;
    }
    return Duration(milliseconds: ms);
  }

  List<List<MapPoint>> get segments {
    final out = <List<MapPoint>>[];
    for (var i = 0; i < points.length; i++) {
      if (i == 0 || breaks.contains(i)) out.add([]);
      out.last.add(points[i].at);
    }
    return out;
  }

  /// Metres walked up to each point.
  List<double> cumulativeM() {
    final out = <double>[];
    var sum = 0.0;
    for (var i = 0; i < points.length; i++) {
      if (i > 0 && !breaks.contains(i)) {
        sum += distanceM(points[i - 1].at, points[i].at);
      }
      out.add(sum);
    }
    return out;
  }

  /// The walk made of the points at [indices] (ascending). The first one
  /// becomes the start, and leaving points out in between is an interruption.
  WalkTrack pick(List<int> indices) {
    if (indices.isEmpty) {
      return WalkTrack(startedAt: startedAt, points: const []);
    }
    final t0 = points[indices.first].t;
    return WalkTrack(
      startedAt: startedAt.add(Duration(milliseconds: t0)),
      points: [for (final i in indices) points[i].withT(points[i].t - t0)],
      breaks: {
        for (var k = 1; k < indices.length; k++)
          if (indices[k] != indices[k - 1] + 1 || breaks.contains(indices[k]))
            k,
      },
    );
  }

  @override
  bool operator ==(Object other) =>
      other is WalkTrack &&
      other.startedAt == startedAt &&
      listEquals(other.points, points) &&
      setEquals(other.breaks, breaks);

  @override
  int get hashCode => Object.hash(
    startedAt,
    Object.hashAll(points),
    Object.hashAllUnordered(breaks),
  );

  @override
  String toString() => 'WalkTrack(<redacted>)';
}

/// [t] without its first [headM] and last [tailM] metres; no points when that
/// is all of it.
WalkTrack trimWalk(
  WalkTrack t, {
  required double headM,
  required double tailM,
}) {
  final cum = t.cumulativeM();
  return t.pick([
    for (var i = 0; i < cum.length; i++)
      if (cum[i] >= headM && cum[i] <= cum.last - tailM) i,
  ]);
}

double _round(double v, int digits) => double.parse(v.toStringAsFixed(digits));

/// The track part of the `POST /v1/spot-walks` body.
Map<String, Object?> walkTrackBody(WalkTrack t) => {
  'startedAt': t.startedAt.toUtc().toIso8601String(),
  'endedAt': t.startedAt
      .add(Duration(milliseconds: t.points.isEmpty ? 0 : t.points.last.t))
      .toUtc()
      .toIso8601String(),
  'points': [
    for (final p in t.points)
      {
        'lat': _round(p.lat, 6),
        'lng': _round(p.lng, 6),
        'acc': _round(p.acc, 1),
        't': p.t,
        if (p.mock) 'mock': true,
      },
  ],
};
