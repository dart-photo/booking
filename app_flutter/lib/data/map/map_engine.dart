// lib/data/map/map_engine.dart
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';

export 'package:photobooking/data/map/geo.dart';
export 'package:photobooking/data/map/map_scene.dart';

/// Where the camera looks: a centre and a zoom level (MapLibre's, 0..22).
@immutable
class MapCamera {
  const MapCamera({required this.lat, required this.lng, required this.zoom});

  final double lat;
  final double lng;
  final double zoom;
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

/// Moves the camera of the map built with it (e.g. "Vị trí của tôi") and, on a
/// scene map, drives the camera the way the viewpoints screens need.
class MapEngineController {
  void Function(MapCamera camera)? _move;
  Future<void> Function(GeoBounds bounds, EdgeInsets padding)? _fit;
  void Function(MapPoint at)? _panTo;
  Future<void> Function(MapPoint at)? _zoomIn;
  Future<void> Function(bool tilted)? _setTilted;
  MapPoint? Function()? _center;

  /// Called by the engine once its map is ready.
  void attach(void Function(MapCamera camera) move) => _move = move;

  /// Called by the engine of [MapEngine.scene] once its map is ready.
  void attachScene({
    required void Function(MapCamera camera) move,
    required Future<void> Function(GeoBounds bounds, EdgeInsets padding) fit,
    required void Function(MapPoint at) panTo,
    required Future<void> Function(MapPoint at) zoomIn,
    required Future<void> Function(bool tilted) setTilted,
    required MapPoint? Function() center,
  }) {
    _move = move;
    _fit = fit;
    _panTo = panTo;
    _zoomIn = zoomIn;
    _setTilted = setTilted;
    _center = center;
  }

  void moveTo(MapCamera camera) => _move?.call(camera);

  /// Centres the map on [at], keeping the user's zoom.
  void panTo(MapPoint at) => _panTo?.call(at);

  /// Frames [bounds] inside [padding].
  Future<void> fit(
    GeoBounds bounds, {
    EdgeInsets padding = const EdgeInsets.all(48),
  }) async => _fit?.call(bounds, padding);

  /// Zooms in on [at] (a cluster expands to where it splits).
  Future<void> zoomIn(MapPoint at) async => _zoomIn?.call(at);

  /// Tilts the camera (60 degrees) or levels it.
  Future<void> setTilted(bool tilted) async => _setTilted?.call(tilted);

  /// The camera centre, null until the map is ready.
  MapPoint? get center => _center?.call();
}

/// The map port (spec 12-12 §4.3): the only place that knows the map SDK is
/// its implementation, `MapLibreMapEngine`. Widget tests use a fake engine,
/// as platform views do not render there.
abstract class MapEngine {
  /// A full-size map with a heat layer of [points] and [markers] on top;
  /// [areas] and [lines] (spot borders and walking paths) are drawn over the
  /// heat and under the markers, and take no taps;
  /// [onCameraIdle] fires once the camera stops (and once after loading).
  /// [onMapError] fires when the style or its tiles cannot be loaded (the
  /// tile host is down or unreachable): then no camera idle will come.
  Widget heatmap({
    required MapCamera initialCamera,
    required List<WeightedPoint> points,
    required HeatStyle style,
    required ValueChanged<MapViewport> onCameraIdle,
    List<SceneArea> areas = const [],
    List<SceneLine> lines = const [],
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

  /// A full-size map of a [scene] (pins, areas, lines, circles, blocks,
  /// optional clusters, hillshade and tilt) framed on [initial]; the engine
  /// redraws whenever [scene] changes. [controller] is attached once the map
  /// is ready. [onTap] reports taps on a pin, a cluster or the bare map;
  /// [onCameraIdle] the camera once it stops, [onUserMove] the user starting to
  /// move the map by hand; [onMapError] as for [heatmap].
  /// With [interactive] false the map cannot be moved by the user.
  Widget scene({
    required MapScene scene,
    required GeoBounds initial,
    bool interactive = true,
    MapEngineController? controller,
    ValueChanged<MapTap>? onTap,
    ValueChanged<MapViewport>? onCameraIdle,
    VoidCallback? onUserMove,
    VoidCallback? onMapError,
  });
}

/// Whether two paths have the same points in the same order. An engine
/// reframes the camera only when the path's content changes, not on every
/// rebuild that hands it a new list.
bool samePath(List<MapPoint> a, List<MapPoint> b) => listEquals(a, b);
