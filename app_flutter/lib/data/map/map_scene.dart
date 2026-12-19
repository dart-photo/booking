// lib/data/map/map_scene.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:photobooking/data/map/geo.dart';

/// How a [ScenePin] is drawn: [dimmed] is faded, [draft] has an orange
/// outline, [gps] is the collector's own position.
enum PinStyle { normal, dimmed, draft, gps }

/// A labelled pin of a [MapScene]. [extrudeM] draws a column of that height
/// when the scene is tilted.
@immutable
class ScenePin {
  const ScenePin({
    required this.id,
    required this.at,
    required this.label,
    required this.color,
    this.style = PinStyle.normal,
    this.extrudeM,
  });

  final String id;
  final MapPoint at;
  final String label;
  final Color color;
  final PinStyle style;
  final double? extrudeM;

  @override
  bool operator ==(Object other) =>
      other is ScenePin &&
      other.id == id &&
      other.at == at &&
      other.label == label &&
      other.color == color &&
      other.style == style &&
      other.extrudeM == extrudeM;

  @override
  int get hashCode => Object.hash(id, at, label, color, style, extrudeM);
}

/// A named polygon (a spot's area).
@immutable
class SceneArea {
  const SceneArea({
    required this.id,
    required this.name,
    required this.color,
    required this.ring,
  });

  final String id;
  final String name;
  final Color color;
  final List<MapPoint> ring;

  @override
  bool operator ==(Object other) =>
      other is SceneArea &&
      other.id == id &&
      other.name == name &&
      other.color == color &&
      listEquals(other.ring, ring);

  @override
  int get hashCode => Object.hash(id, name, color, Object.hashAll(ring));
}

/// A polyline (a walking path).
@immutable
class SceneLine {
  const SceneLine({
    required this.id,
    required this.points,
    required this.color,
    this.dashed = false,
  });

  final String id;
  final List<MapPoint> points;
  final Color color;
  final bool dashed;

  @override
  bool operator ==(Object other) =>
      other is SceneLine &&
      other.id == id &&
      other.color == color &&
      other.dashed == dashed &&
      listEquals(other.points, points);

  @override
  int get hashCode => Object.hash(id, color, dashed, Object.hashAll(points));
}

/// A filled circle of [radiusM] metres (the "near the spot" ring).
@immutable
class SceneCircle {
  const SceneCircle({
    required this.center,
    required this.radiusM,
    required this.color,
  });

  final MapPoint center;
  final double radiusM;
  final Color color;

  @override
  bool operator ==(Object other) =>
      other is SceneCircle &&
      other.center == center &&
      other.radiusM == radiusM &&
      other.color == color;

  @override
  int get hashCode => Object.hash(center, radiusM, color);
}

/// Everything a viewpoints map draws; the engine redraws on every change.
@immutable
class MapScene {
  const MapScene({
    this.pins = const [],
    this.areas = const [],
    this.lines = const [],
    this.circles = const [],
    this.clusterPins = false,
    this.hillshade = true,
    this.tilted = false,
  });

  final List<ScenePin> pins;
  final List<SceneArea> areas;
  final List<SceneLine> lines;
  final List<SceneCircle> circles;
  final bool clusterPins;
  final bool hillshade;
  final bool tilted;

  @override
  bool operator ==(Object other) =>
      other is MapScene &&
      other.clusterPins == clusterPins &&
      other.hillshade == hillshade &&
      other.tilted == tilted &&
      listEquals(other.pins, pins) &&
      listEquals(other.areas, areas) &&
      listEquals(other.lines, lines) &&
      listEquals(other.circles, circles);

  @override
  int get hashCode => Object.hash(
    clusterPins,
    hillshade,
    tilted,
    Object.hashAll(pins),
    Object.hashAll(areas),
    Object.hashAll(lines),
    Object.hashAll(circles),
  );
}

/// What the user tapped on a scene map.
sealed class MapTap {
  const MapTap();
}

final class PinTapped extends MapTap {
  const PinTapped(this.pinId);
  final String pinId;
}

final class ClusterTapped extends MapTap {
  const ClusterTapped(this.at);
  final MapPoint at;
}

final class MapTapped extends MapTap {
  const MapTapped(this.at);
  final MapPoint at;
}
