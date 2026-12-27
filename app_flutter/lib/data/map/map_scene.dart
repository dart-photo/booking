// lib/data/map/map_scene.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Color, IconData;
import 'package:photobooking/data/map/geo.dart';

/// How a [ScenePin] is drawn: [dimmed] is faded, [draft] has an orange
/// outline, [gps] is the user's own position (never part of a cluster).
enum PinStyle { normal, dimmed, draft, gps }

/// The picture of a person's pin: a figure ([icon]), else their photo, else
/// their [initial].
@immutable
class PinFace {
  const PinFace({this.icon, this.photoUrl, this.initial = ''});

  final IconData? icon;
  final String? photoUrl;
  final String initial;

  @override
  bool operator ==(Object other) =>
      other is PinFace &&
      other.icon == icon &&
      other.photoUrl == photoUrl &&
      other.initial == initial;

  @override
  int get hashCode => Object.hash(icon, photoUrl, initial);
}

/// A labelled pin of a [MapScene]. With a [face] that picture replaces the dot. [extrudeM] draws a column of that height
/// when the scene is tilted. A [PinStyle.gps] pin with a [headingDeg] (degrees
/// from north) shows the way the phone points.
@immutable
class ScenePin {
  const ScenePin({
    required this.id,
    required this.at,
    required this.label,
    required this.color,
    this.style = PinStyle.normal,
    this.extrudeM,
    this.face,
    this.headingDeg,
  });

  final String id;
  final MapPoint at;
  final String label;
  final Color color;
  final PinStyle style;
  final double? extrudeM;
  final PinFace? face;
  final double? headingDeg;

  @override
  bool operator ==(Object other) =>
      other is ScenePin &&
      other.id == id &&
      other.at == at &&
      other.label == label &&
      other.color == color &&
      other.style == style &&
      other.extrudeM == extrudeM &&
      other.face == face &&
      other.headingDeg == headingDeg;

  @override
  int get hashCode =>
      Object.hash(id, at, label, color, style, extrudeM, face, headingDeg);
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

/// A solid shape standing on the map (a building, a bridge deck): [ring] raised
/// from [baseM] to [heightM] metres above the ground.
@immutable
class SceneBlock {
  const SceneBlock({
    required this.id,
    required this.ring,
    required this.color,
    required this.heightM,
    this.baseM = 0,
  });

  final String id;
  final List<MapPoint> ring;
  final Color color;
  final double heightM;
  final double baseM;

  @override
  bool operator ==(Object other) =>
      other is SceneBlock &&
      other.id == id &&
      other.color == color &&
      other.heightM == heightM &&
      other.baseM == baseM &&
      listEquals(other.ring, ring);

  @override
  int get hashCode =>
      Object.hash(id, color, heightM, baseM, Object.hashAll(ring));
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

/// The parts of a [MapScene] an engine sends to the map separately.
enum SceneLayer { pins, gps, areas, lines, circles, blocks }

/// Everything a scene map draws; the engine redraws what changed
/// ([changedFrom]). While [tilted] the user can turn and tilt it by hand.
@immutable
class MapScene {
  const MapScene({
    this.pins = const [],
    this.areas = const [],
    this.lines = const [],
    this.circles = const [],
    this.blocks = const [],
    this.clusterPins = false,
    this.hillshade = true,
    this.tilted = false,
  });

  final List<ScenePin> pins;
  final List<SceneArea> areas;
  final List<SceneLine> lines;
  final List<SceneCircle> circles;
  final List<SceneBlock> blocks;
  final bool clusterPins;
  final bool hillshade;
  final bool tilted;

  /// The [pins] without the user's own position.
  List<ScenePin> get placePins => [
    for (final p in pins)
      if (p.style != PinStyle.gps) p,
  ];

  /// The user's own position.
  List<ScenePin> get gpsPins => [
    for (final p in pins)
      if (p.style == PinStyle.gps) p,
  ];

  /// The layers whose content differs from [old] (all of them without one), so
  /// a person walking does not send the buildings again.
  Set<SceneLayer> changedFrom(MapScene? old) {
    if (old == null) return SceneLayer.values.toSet();
    final pinsChanged = !listEquals(placePins, old.placePins);
    bool column(ScenePin p) => p.extrudeM != null;
    return {
      if (pinsChanged) SceneLayer.pins,
      if (!listEquals(gpsPins, old.gpsPins)) SceneLayer.gps,
      if (!listEquals(areas, old.areas)) SceneLayer.areas,
      if (!listEquals(lines, old.lines)) SceneLayer.lines,
      if (!listEquals(circles, old.circles)) SceneLayer.circles,
      // Pin columns are drawn with the blocks.
      if (!listEquals(blocks, old.blocks) ||
          pinsChanged && (pins.any(column) || old.pins.any(column)))
        SceneLayer.blocks,
    };
  }

  @override
  bool operator ==(Object other) =>
      other is MapScene &&
      other.clusterPins == clusterPins &&
      other.hillshade == hillshade &&
      other.tilted == tilted &&
      listEquals(other.pins, pins) &&
      listEquals(other.areas, areas) &&
      listEquals(other.lines, lines) &&
      listEquals(other.circles, circles) &&
      listEquals(other.blocks, blocks);

  @override
  int get hashCode => Object.hash(
    clusterPins,
    hillshade,
    tilted,
    Object.hashAll(pins),
    Object.hashAll(areas),
    Object.hashAll(lines),
    Object.hashAll(circles),
    Object.hashAll(blocks),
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
