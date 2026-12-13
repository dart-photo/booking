// lib/data/map/map_engine.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';

/// Where the camera looks: a centre and a zoom level (MapLibre's, 0..22).
@immutable
class MapCamera {
  const MapCamera({required this.lat, required this.lng, required this.zoom});

  final double lat;
  final double lng;
  final double zoom;
}

/// A place on the map, in degrees.
@immutable
class MapPoint {
  const MapPoint({required this.lat, required this.lng});

  final double lat;
  final double lng;

  @override
  bool operator ==(Object other) =>
      other is MapPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);
}

/// What the map shows after the camera stopped: the visible box and zoom.
@immutable
class MapViewport {
  const MapViewport({required this.bounds, required this.zoom});

  final GeoBounds bounds;
  final double zoom;
}

/// One heat point. [weight] is `log(1 + count)`; the engine divides it by
/// [HeatStyle.maxWeight].
@immutable
class WeightedPoint {
  const WeightedPoint({
    required this.lat,
    required this.lng,
    required this.weight,
  });

  final double lat;
  final double lng;
  final double weight;
}

/// How heat is drawn: [color] (the `accent` token) at the alphas of
/// [alphaStops] along the normalised density, transparent first and the full
/// colour last; [maxWeight] is the largest weight of the current answer, so
/// the busiest place is always the full colour; [opacity] fades the layer.
@immutable
class HeatStyle {
  const HeatStyle({
    required this.color,
    required this.maxWeight,
    this.alphaStops = const [0, .25, .55, 1.0],
    this.opacity = 1,
  });

  final Color color;
  final double maxWeight;
  final List<double> alphaStops;
  final double opacity;
}

/// A Flutter widget pinned at [lat]/[lng] above the map.
@immutable
class MapMarker {
  const MapMarker({
    required this.id,
    required this.lat,
    required this.lng,
    required this.child,
    required this.onTap,
  });

  final String id;
  final double lat;
  final double lng;
  final Widget child;
  final VoidCallback onTap;
}

/// Moves the camera of the map built with it (e.g. "Vị trí của tôi").
class MapEngineController {
  void Function(MapCamera camera)? _move;

  /// Called by the engine once its map is ready.
  void attach(void Function(MapCamera camera) move) => _move = move;

  void moveTo(MapCamera camera) => _move?.call(camera);
}

/// The map port (spec 12-12 §4.3): the only place that knows the map SDK is
/// its implementation, `MapLibreMapEngine`. Widget tests use a fake engine,
/// as platform views do not render there.
abstract class MapEngine {
  /// A full-size map with a heat layer of [points] and [markers] on top;
  /// [onCameraIdle] fires once the camera stops (and once after loading).
  /// [onMapError] fires when the style or its tiles cannot be loaded (the
  /// tile host is down or unreachable): then no camera idle will come.
  Widget heatmap({
    required MapCamera initialCamera,
    required List<WeightedPoint> points,
    required HeatStyle style,
    required ValueChanged<MapViewport> onCameraIdle,
    List<MapMarker> markers = const [],
    MapEngineController? controller,
    VoidCallback? onMapError,
  });

  /// A full-size map framing [path], drawn as a dashed line in [lineColor]
  /// from its first point to its last, with [markers] on top (S29.12 map
  /// view). [onMapError] as for [heatmap].
  Widget route({
    required List<MapPoint> path,
    required Color lineColor,
    List<MapMarker> markers = const [],
    VoidCallback? onMapError,
  });
}

/// Whether two paths have the same points in the same order. An engine
/// reframes the camera only when the path's content changes, not on every
/// rebuild that hands it a new list.
bool samePath(List<MapPoint> a, List<MapPoint> b) => listEquals(a, b);
