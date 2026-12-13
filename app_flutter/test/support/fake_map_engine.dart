// test/support/fake_map_engine.dart
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/map/map_engine.dart';

/// A [MapEngine] for widget tests (platform views do not render there): it
/// records what the layer hands it, lets the test move the camera with
/// [idle], and shows the markers as plain tappable boxes keyed
/// `marker-<id>`.
class FakeMapEngine implements MapEngine {
  List<WeightedPoint> points = const [];
  HeatStyle? style;
  List<MapMarker> markers = const [];
  MapCamera? initialCamera;
  ValueChanged<MapViewport>? _onIdle;
  VoidCallback? _onError;
  final moves = <MapCamera>[];
  var builds = 0;

  /// The last [route]: its line, oldest point first, and colour.
  List<MapPoint> path = const [];
  Color? lineColor;

  /// Reports the camera as stopped at [viewport], as the map does after a
  /// drag or zoom.
  void idle(MapViewport viewport) => _onIdle!(viewport);

  /// Reports that the style or its tiles could not be loaded.
  void failMap() => _onError!();

  @override
  Widget route({
    required List<MapPoint> path,
    required Color lineColor,
    List<MapMarker> markers = const [],
    VoidCallback? onMapError,
  }) {
    builds++;
    this.path = path;
    this.lineColor = lineColor;
    this.markers = markers;
    _onError = onMapError;
    return _markerBox(markers);
  }

  @override
  Widget heatmap({
    required MapCamera initialCamera,
    required List<WeightedPoint> points,
    required HeatStyle style,
    required ValueChanged<MapViewport> onCameraIdle,
    List<MapMarker> markers = const [],
    MapEngineController? controller,
    VoidCallback? onMapError,
  }) {
    builds++;
    this.initialCamera ??= initialCamera;
    this.points = points;
    this.style = style;
    this.markers = markers;
    _onIdle = onCameraIdle;
    _onError = onMapError;
    controller?.attach(moves.add);
    return _markerBox(markers);
  }

  static Widget _markerBox(List<MapMarker> markers) {
    return SizedBox.expand(
      key: const Key('fake-map'),
      // Centred, clear of the chips and cards the layer puts on top.
      child: Center(
        child: Wrap(
        children: [
          for (final m in markers)
            GestureDetector(
              key: Key('marker-${m.id}'),
              onTap: m.onTap,
              child: SizedBox(width: 40, height: 40, child: m.child),
            ),
          ],
        ),
      ),
    );
  }
}
