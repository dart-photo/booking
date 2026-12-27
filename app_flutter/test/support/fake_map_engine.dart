// test/support/fake_map_engine.dart
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/tile_packs.dart';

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

  /// What the last [heatmap] draws over the heat.
  List<SceneArea> areas = const [];
  List<SceneLine> lines = const [];

  /// The last [route]: its line, oldest point first, and colour.
  List<MapPoint> path = const [];
  Color? lineColor;

  /// The scene maps (`scene`): every scene handed in, the first frame, the
  /// controller calls (`fit`, `panTo`, `zoomIn:<lat>,<lng>`, `setTilted:<bool>`,
  /// `move`) and the camera centre the controller reports.
  final scenes = <MapScene>[];
  GeoBounds? sceneInitial;
  bool? sceneInteractive;
  final controllerCalls = <String>[];

  /// The padding of every `fit`.
  final fitPaddings = <EdgeInsets>[];

  /// The point of every `panTo`.
  final pans = <MapPoint>[];
  MapPoint? sceneCenter;
  ValueChanged<MapTap>? _onTap;
  ValueChanged<MapViewport>? _onSceneIdle;
  VoidCallback? _onUserMove;

  MapScene get lastScene => scenes.last;

  /// Reports a tap on the scene map.
  void tapScene(MapTap tap) => _onTap!(tap);

  /// Reports that the user started to move the scene map by hand.
  void dragScene() => _onUserMove!();

  /// Reports the scene camera as stopped at [viewport].
  void sceneIdle(MapViewport viewport) => _onSceneIdle!(viewport);

  /// Reports the camera as stopped at [viewport], as the map does after a
  /// drag or zoom.
  void idle(MapViewport viewport) => _onIdle!(viewport);

  /// Reports that the style or its tiles could not be loaded.
  void failMap() => _onError!();

  @override
  Widget scene({
    required MapScene scene,
    required GeoBounds initial,
    bool interactive = true,
    MapEngineController? controller,
    ValueChanged<MapTap>? onTap,
    ValueChanged<MapViewport>? onCameraIdle,
    VoidCallback? onUserMove,
    VoidCallback? onMapError,
  }) {
    builds++;
    scenes.add(scene);
    sceneInitial ??= initial;
    sceneInteractive = interactive;
    _onTap = onTap;
    _onSceneIdle = onCameraIdle;
    _onUserMove = onUserMove;
    _onError = onMapError;
    controller?.attachScene(
      move: (c) {
        controllerCalls.add('move');
        moves.add(c);
      },
      fit: (b, p) async {
        controllerCalls.add('fit');
        fitPaddings.add(p);
      },
      panTo: (at) {
        controllerCalls.add('panTo');
        pans.add(at);
      },
      zoomIn: (at) async => controllerCalls.add('zoomIn:${at.lat},${at.lng}'),
      setTilted: (t) async => controllerCalls.add('setTilted:$t'),
      center: () => sceneCenter,
    );
    return const SizedBox.expand(key: Key('fake-map'));
  }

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
    List<SceneArea> areas = const [],
    List<SceneLine> lines = const [],
    List<MapMarker> markers = const [],
    MapEngineController? controller,
    VoidCallback? onMapError,
  }) {
    builds++;
    this.initialCamera ??= initialCamera;
    this.points = points;
    this.style = style;
    this.areas = areas;
    this.lines = lines;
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

/// A [TilePackStore] that records the spots it was asked to keep.
class FakeTilePacks implements TilePackStore {
  final ensured = <String>[];
  final bounds = <GeoBounds>[];
  var inits = 0;

  @override
  Future<void> init() async => inits++;

  @override
  Future<void> ensurePack(String spotId, GeoBounds b) async {
    ensured.add(spotId);
    bounds.add(b);
  }

  @override
  Future<List<TilePack>> packs() async => const [];
}
