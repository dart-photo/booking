// lib/data/map/maplibre_map_engine.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show debugPrint, listEquals;
import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:photobooking/core/theme/tokens.g.dart';
import 'package:photobooking/data/map/city_buildings.dart';
import 'package:photobooking/data/map/latest_runner.dart';
import 'package:photobooking/data/map/map_config.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/pin_image.dart';
import 'package:photobooking/data/map/tile_packs.dart';

/// [MapEngine] on `maplibre_gl` with OpenFreeMap vector tiles (owner,
/// 2026-12-12: no API key, no tile contract). The only file that imports the
/// SDK. The heat map and route views have the screen draw the attribution text
/// (`s2913_attr`), so the SDK's own button is off there; the scene map keeps
/// the SDK's button on and `AppMap` draws the credit line. Native MapLibre keeps its ambient tile cache;
/// when tiles fail the map is blank but the layer and markers still work.
class MapLibreMapEngine implements MapEngine {
  const MapLibreMapEngine({
    this.styleUrl = openFreeMapStyle,
    this.demTileUrl = MapConfig.defaultDemTileUrl,
    this.styleTimeout = const Duration(seconds: 12),
    this.buildings,
  });

  static const openFreeMapStyle = MapConfig.defaultStyleUrl;

  /// Builds the engine from build-time [MapConfig].
  MapLibreMapEngine.fromConfig(MapConfig config, {this.buildings})
    : styleUrl = config.styleUrl,
      demTileUrl = config.demTileUrl,
      styleTimeout = const Duration(seconds: 12);

  final String styleUrl;

  /// Terrarium DEM tile template for the scene map's hillshade.
  final String demTileUrl;

  /// A style that has not loaded by then counts as a tile failure.
  final Duration styleTimeout;

  /// Our own 3D buildings for the scene map; null draws the base map's.
  final Future<CityBuildings?> Function()? buildings;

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
  }) => _MapLibreHeatmap(
    styleUrl: styleUrl,
    styleTimeout: styleTimeout,
    onMapError: onMapError,
    initialCamera: initialCamera,
    points: points,
    style: style,
    onCameraIdle: onCameraIdle,
    areas: areas,
    lines: lines,
    markers: markers,
    controller: controller,
  );

  @override
  Widget route({
    required List<MapPoint> path,
    required Color lineColor,
    List<MapMarker> markers = const [],
    VoidCallback? onMapError,
  }) => _MapLibreRoute(
    styleUrl: styleUrl,
    styleTimeout: styleTimeout,
    onMapError: onMapError,
    path: path,
    lineColor: lineColor,
    markers: markers,
  );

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
  }) => _MapLibreScene(
    styleUrl: styleUrl,
    demTileUrl: demTileUrl,
    styleTimeout: styleTimeout,
    buildings: buildings,
    scene: scene,
    initial: initial,
    interactive: interactive,
    controller: controller,
    onTap: onTap,
    onCameraIdle: onCameraIdle,
    onUserMove: onUserMove,
    onMapError: onMapError,
  );
}

class _MapLibreHeatmap extends StatefulWidget {
  const _MapLibreHeatmap({
    required this.styleUrl,
    required this.styleTimeout,
    required this.onMapError,
    required this.initialCamera,
    required this.points,
    required this.style,
    required this.onCameraIdle,
    required this.areas,
    required this.lines,
    required this.markers,
    required this.controller,
  });

  final String styleUrl;
  final Duration styleTimeout;
  final VoidCallback? onMapError;
  final MapCamera initialCamera;
  final List<WeightedPoint> points;
  final HeatStyle style;
  final ValueChanged<MapViewport> onCameraIdle;
  final List<SceneArea> areas;
  final List<SceneLine> lines;
  final List<MapMarker> markers;
  final MapEngineController? controller;

  @override
  State<_MapLibreHeatmap> createState() => _MapLibreHeatmapState();
}

class _MapLibreHeatmapState extends State<_MapLibreHeatmap> {
  static const _source = 'checkin-heat';
  static const _layer = 'checkin-heat-layer';
  static const _areas = 'spot-areas';
  static const _lines = 'spot-lines';

  MapLibreMapController? _map;
  var _ready = false;
  var _failed = false;
  Timer? _styleTimer;

  @override
  void initState() {
    super.initState();
    // MapLibre reports no error for a style that never arrives (OpenFreeMap
    // down or unreachable): give up after [styleTimeout].
    _styleTimer = Timer(widget.styleTimeout, _fail);
  }

  @override
  void dispose() {
    _styleTimer?.cancel();
    super.dispose();
  }

  void _fail() {
    if (_ready || _failed || !mounted) return;
    _failed = true;
    widget.onMapError?.call();
  }

  List<Offset?> _marks = const [];

  @override
  void didUpdateWidget(_MapLibreHeatmap old) {
    super.didUpdateWidget(old);
    if (!_ready) return;
    if (!identical(old.points, widget.points)) {
      unawaited(_map!.setGeoJsonSource(_source, _geojson(widget.points)));
    }
    if (!identical(old.style, widget.style)) {
      unawaited(_map!.setLayerProperties(_layer, _heat(widget.style)));
    }
    if (!listEquals(old.areas, widget.areas) ||
        !listEquals(old.lines, widget.lines)) {
      unawaited(_shapes.run((areas: widget.areas, lines: widget.lines)));
    }
    if (!identical(old.markers, widget.markers)) unawaited(_placeMarkers());
  }

  late final _shapes =
      LatestRunner<({List<SceneArea> areas, List<SceneLine> lines})>((s) async {
        final map = _map;
        if (map == null || !mounted) return;
        await map.setGeoJsonSource(_areas, _areasJson(s.areas));
        await map.setGeoJsonSource(_lines, _linesJson(s.lines));
      });

  static Map<String, dynamic> _geojson(List<WeightedPoint> points) => {
    'type': 'FeatureCollection',
    'features': [
      for (final p in points)
        {
          'type': 'Feature',
          'geometry': {
            'type': 'Point',
            'coordinates': [p.lng, p.lat],
          },
          'properties': {'w': p.weight},
        },
    ],
  };

  static String _rgba(Color c, double alpha) =>
      'rgba(${(c.r * 255).round()},${(c.g * 255).round()},'
      '${(c.b * 255).round()},$alpha)';

  static HeatmapLayerProperties _heat(HeatStyle s) {
    final stops = s.alphaStops;
    final max = s.maxWeight > 0 ? s.maxWeight : 1.0;
    return HeatmapLayerProperties(
      // log(1 + n) over the page maximum: the busiest place is the accent.
      heatmapWeight: [
        '/',
        ['get', 'w'],
        max,
      ],
      heatmapColor: [
        'interpolate',
        ['linear'],
        ['heatmap-density'],
        for (final (i, a) in stops.indexed) ...[
          stops.length == 1 ? 1 : i / (stops.length - 1),
          _rgba(s.color, a),
        ],
      ],
      heatmapRadius: [
        'interpolate',
        ['linear'],
        ['zoom'],
        0,
        6,
        9,
        24,
        15,
        48,
      ],
      heatmapIntensity: 1,
      heatmapOpacity: s.opacity,
    );
  }

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null || _failed) return;
    _styleTimer?.cancel();
    try {
      await map.addGeoJsonSource(_source, _geojson(widget.points));
      await map.addHeatmapLayer(_source, _layer, _heat(widget.style));
      await _addAreas(map, _areas, widget.areas);
      await _addLines(map, _lines, widget.lines);
    } catch (_) {
      _fail();
      return;
    }
    _ready = true;
    await _idle();
  }

  Future<void> _idle() async {
    final map = _map;
    if (map == null || !mounted) return;
    final region = await map.getVisibleRegion();
    final zoom = map.cameraPosition?.zoom ?? widget.initialCamera.zoom;
    if (!mounted) return;
    widget.onCameraIdle(
      MapViewport(
        bounds: GeoBounds(
          west: region.southwest.longitude,
          south: region.southwest.latitude,
          east: region.northeast.longitude,
          north: region.northeast.latitude,
        ),
        zoom: zoom,
      ),
    );
    await _placeMarkers();
  }

  Future<void> _placeMarkers() async {
    final map = _map;
    final markers = widget.markers;
    if (map == null || markers.isEmpty) {
      if (_marks.isNotEmpty && mounted) setState(() => _marks = const []);
      return;
    }
    final points = await map.toScreenLocationBatch([
      for (final m in markers) LatLng(m.lat, m.lng),
    ]);
    if (!mounted || !identical(markers, widget.markers)) return;
    setState(() {
      _marks = [for (final p in points) Offset(p.x.toDouble(), p.y.toDouble())];
    });
  }

  void _move(MapCamera c) => unawaited(
    _map?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(c.lat, c.lng), c.zoom),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = widget.initialCamera;
    const size = 40.0;
    return Stack(
      children: [
        Positioned.fill(
          child: MapLibreMap(
            styleString: widget.styleUrl,
            initialCameraPosition: CameraPosition(
              target: LatLng(c.lat, c.lng),
              zoom: c.zoom,
            ),
            trackCameraPosition: true,
            compassEnabled: false,
            rotateGesturesEnabled: false,
            tiltGesturesEnabled: false,
            attributionEnabled: false,
            onMapCreated: (map) {
              _map = map;
              widget.controller?.attach(_move);
            },
            onStyleLoadedCallback: () => unawaited(_onStyleLoaded()),
            onCameraMove: (_) => unawaited(_placeMarkers()),
            onCameraIdle: () => unawaited(_idle()),
          ),
        ),
        if (_marks.length == widget.markers.length)
          for (final (i, m) in widget.markers.indexed)
            if (_marks[i] case final Offset at)
              Positioned(
                left: at.dx - size / 2,
                top: at.dy - size / 2,
                width: size,
                height: size,
                child: GestureDetector(
                  key: ValueKey('marker-${m.id}'),
                  onTap: m.onTap,
                  child: m.child,
                ),
              ),
      ],
    );
  }
}

/// S29.12 map view: a dashed line through [path] (old → new) framed by the
/// camera, and Flutter [markers] placed on screen like the heat map's.
class _MapLibreRoute extends StatefulWidget {
  const _MapLibreRoute({
    required this.styleUrl,
    required this.styleTimeout,
    required this.onMapError,
    required this.path,
    required this.lineColor,
    required this.markers,
  });

  final String styleUrl;
  final Duration styleTimeout;
  final VoidCallback? onMapError;
  final List<MapPoint> path;
  final Color lineColor;
  final List<MapMarker> markers;

  @override
  State<_MapLibreRoute> createState() => _MapLibreRouteState();
}

class _MapLibreRouteState extends State<_MapLibreRoute> {
  static const _source = 'checkin-route';
  static const _layer = 'checkin-route-layer';

  /// Viet Nam as a whole until the path is framed.
  static const _vietnam = CameraPosition(target: LatLng(16.05, 106.5), zoom: 5);

  MapLibreMapController? _map;
  var _ready = false;
  var _failed = false;
  Timer? _styleTimer;
  List<Offset?> _marks = const [];

  @override
  void initState() {
    super.initState();
    _styleTimer = Timer(widget.styleTimeout, _fail);
  }

  @override
  void dispose() {
    _styleTimer?.cancel();
    super.dispose();
  }

  void _fail() {
    if (_ready || _failed || !mounted) return;
    _failed = true;
    widget.onMapError?.call();
  }

  @override
  void didUpdateWidget(_MapLibreRoute old) {
    super.didUpdateWidget(old);
    if (!_ready) return;
    // A rebuild with the same points (back from S29.02, a theme change)
    // keeps the camera where the user left it.
    if (!samePath(old.path, widget.path)) {
      unawaited(_map!.setGeoJsonSource(_source, _geojson(widget.path)));
      unawaited(_frame());
    }
    if (!identical(old.markers, widget.markers)) unawaited(_placeMarkers());
  }

  static Map<String, dynamic> _geojson(List<MapPoint> path) => {
    'type': 'FeatureCollection',
    'features': [
      if (path.length >= 2)
        {
          'type': 'Feature',
          'geometry': {
            'type': 'LineString',
            'coordinates': [
              for (final p in path) [p.lng, p.lat],
            ],
          },
          'properties': <String, dynamic>{},
        },
    ],
  };

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null || _failed) return;
    _styleTimer?.cancel();
    try {
      await map.addGeoJsonSource(_source, _geojson(widget.path));
      await map.addLineLayer(
        _source,
        _layer,
        LineLayerProperties(
          lineColor: _hex(widget.lineColor),
          lineWidth: 2.5,
          lineDasharray: [2, 1.6],
          lineCap: 'round',
        ),
      );
    } catch (_) {
      _fail();
      return;
    }
    _ready = true;
    await _frame();
    await _placeMarkers();
  }

  /// Fits the whole path, clear of the top bar and the collapsed sheet; one
  /// stop is shown close up.
  Future<void> _frame() async {
    final map = _map;
    final path = widget.path;
    if (map == null || path.isEmpty) return;
    if (path.length == 1) {
      await map.moveCamera(
        CameraUpdate.newLatLngZoom(LatLng(path.first.lat, path.first.lng), 13),
      );
      return;
    }
    var south = path.first.lat, north = south;
    var west = path.first.lng, east = west;
    for (final p in path) {
      if (p.lat < south) south = p.lat;
      if (p.lat > north) north = p.lat;
      if (p.lng < west) west = p.lng;
      if (p.lng > east) east = p.lng;
    }
    await map.moveCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(south, west),
          northeast: LatLng(north, east),
        ),
        left: 48,
        top: 96,
        right: 48,
        bottom: 260,
      ),
    );
  }

  Future<void> _placeMarkers() async {
    final map = _map;
    final markers = widget.markers;
    if (map == null || markers.isEmpty) {
      if (_marks.isNotEmpty && mounted) setState(() => _marks = const []);
      return;
    }
    final points = await map.toScreenLocationBatch([
      for (final m in markers) LatLng(m.lat, m.lng),
    ]);
    if (!mounted || !identical(markers, widget.markers)) return;
    setState(() {
      _marks = [for (final p in points) Offset(p.x.toDouble(), p.y.toDouble())];
    });
  }

  @override
  Widget build(BuildContext context) {
    const size = 40.0;
    return Stack(
      children: [
        Positioned.fill(
          child: MapLibreMap(
            styleString: widget.styleUrl,
            initialCameraPosition: _vietnam,
            trackCameraPosition: true,
            compassEnabled: false,
            rotateGesturesEnabled: false,
            tiltGesturesEnabled: false,
            attributionEnabled: false,
            onMapCreated: (map) => _map = map,
            onStyleLoadedCallback: () => unawaited(_onStyleLoaded()),
            onCameraMove: (_) => unawaited(_placeMarkers()),
            onCameraIdle: () => unawaited(_placeMarkers()),
          ),
        ),
        if (_marks.length == widget.markers.length)
          for (final (i, m) in widget.markers.indexed)
            if (_marks[i] case final Offset at)
              Positioned(
                left: at.dx - size / 2,
                top: at.dy - size / 2,
                width: size,
                height: size,
                child: GestureDetector(
                  key: ValueKey('marker-${m.id}'),
                  onTap: m.onTap,
                  child: m.child,
                ),
              ),
      ],
    );
  }
}

String _hex(Color c) =>
    '#${[c.r, c.g, c.b].map((v) => (v * 255).round().toRadixString(16).padLeft(2, '0')).join()}';

List<double> _pt(MapPoint p) => [p.lng, p.lat];

Map<String, dynamic> _collection(List<Map<String, dynamic>> f) => {
  'type': 'FeatureCollection',
  'features': f,
};

Map<String, dynamic> _feature(
  Map<String, dynamic> geometry,
  Map<String, dynamic> properties,
) => {'type': 'Feature', 'geometry': geometry, 'properties': properties};

Map<String, dynamic> _polygon(List<MapPoint> ring) => {
  'type': 'Polygon',
  'coordinates': [
    [for (final p in ring) _pt(p), if (ring.isNotEmpty) _pt(ring.first)],
  ],
};

Map<String, dynamic> _areasJson(List<SceneArea> areas) => _collection([
  for (final a in areas)
    _feature(_polygon(a.ring), {'id': a.id, 'color': _hex(a.color)}),
]);

Map<String, dynamic> _linesJson(List<SceneLine> lines) => _collection([
  for (final l in lines)
    _feature(
      {
        'type': 'LineString',
        'coordinates': [for (final p in l.points) _pt(p)],
      },
      {'id': l.id, 'color': _hex(l.color), 'dashed': l.dashed},
    ),
]);

/// Adds [source] with [areas] and its layers `<source>-fill` and
/// `<source>-line`; taps go through them.
Future<void> _addAreas(
  MapLibreMapController map,
  String source,
  List<SceneArea> areas,
) async {
  await map.addGeoJsonSource(source, _areasJson(areas));
  await map.addFillLayer(
    source,
    '$source-fill',
    const FillLayerProperties(fillColor: ['get', 'color'], fillOpacity: 0.18),
    enableInteraction: false,
  );
  await map.addLineLayer(
    source,
    '$source-line',
    const LineLayerProperties(lineColor: ['get', 'color'], lineWidth: 2),
    enableInteraction: false,
  );
}

/// Adds [source] with [lines] and its layers `<source>-solid` and
/// `<source>-dashed`; taps go through them.
Future<void> _addLines(
  MapLibreMapController map,
  String source,
  List<SceneLine> lines,
) async {
  await map.addGeoJsonSource(source, _linesJson(lines));
  await map.addLineLayer(
    source,
    '$source-solid',
    const LineLayerProperties(
      lineColor: ['get', 'color'],
      lineWidth: 3,
      lineCap: 'round',
    ),
    filter: [
      '!',
      ['get', 'dashed'],
    ],
    enableInteraction: false,
  );
  await map.addLineLayer(
    source,
    '$source-dashed',
    const LineLayerProperties(
      lineColor: ['get', 'color'],
      lineWidth: 3,
      lineDasharray: [2, 2],
    ),
    filter: ['get', 'dashed'],
    enableInteraction: false,
  );
}

/// The scene map (S29.07+): hillshade, areas, lines, circles, blocks and pins
/// (optionally clustered, optionally as columns) drawn from a [MapScene]
/// through GeoJSON sources; a change sends only the sources it touches.
class _MapLibreScene extends StatefulWidget {
  const _MapLibreScene({
    required this.styleUrl,
    required this.demTileUrl,
    required this.styleTimeout,
    required this.buildings,
    required this.scene,
    required this.initial,
    required this.interactive,
    required this.controller,
    required this.onTap,
    required this.onCameraIdle,
    required this.onUserMove,
    required this.onMapError,
  });

  final String styleUrl;
  final String demTileUrl;
  final Duration styleTimeout;
  final Future<CityBuildings?> Function()? buildings;
  final MapScene scene;
  final GeoBounds initial;
  final bool interactive;
  final MapEngineController? controller;
  final ValueChanged<MapTap>? onTap;
  final ValueChanged<MapViewport>? onCameraIdle;
  final VoidCallback? onUserMove;
  final VoidCallback? onMapError;

  @override
  State<_MapLibreScene> createState() => _MapLibreSceneState();
}

class _MapLibreSceneState extends State<_MapLibreScene> {
  /// The 3D buildings of the base style.
  static const _baseBuildings = 'building-3d';
  static const _dem = 'dem';
  static const _hillshade = 'vp-hillshade';
  static const _areas = 'vp-areas';
  static const _lines = 'vp-lines';
  static const _circles = 'vp-circles';
  static const _pins = 'vp-pins';
  static const _gps = 'vp-gps';
  static const _extrude = 'vp-extrude';
  static const _tappable = [
    'vp-cluster',
    'vp-pin',
    'vp-pin-face',
    'vp-pin-label',
  ];
  static const _pinLayers = [
    'vp-pin-face',
    'vp-pin-label',
    'vp-pin',
    'vp-cluster-count',
    'vp-cluster',
  ];
  static const _font = ['Noto Sans Regular'];

  MapLibreMapController? _map;
  var _ready = false;
  var _failed = false;
  late bool _clustered = widget.scene.clusterPins;
  late bool _tilted = widget.scene.tilted;
  Timer? _styleTimer;

  @override
  void initState() {
    super.initState();
    _styleTimer = Timer(widget.styleTimeout, _fail);
  }

  @override
  void dispose() {
    _styleTimer?.cancel();
    super.dispose();
  }

  void _fail() {
    if (_ready || _failed || !mounted) return;
    _failed = true;
    widget.onMapError?.call();
  }

  static List<MapPoint> _square(MapPoint c, double halfM) {
    final d = halfM / GeoBounds.metersPerDegree;
    final dLng = d / math.max(math.cos(c.lat * math.pi / 180), 0.01);
    return [
      MapPoint(lat: c.lat - d, lng: c.lng - dLng),
      MapPoint(lat: c.lat - d, lng: c.lng + dLng),
      MapPoint(lat: c.lat + d, lng: c.lng + dLng),
      MapPoint(lat: c.lat + d, lng: c.lng - dLng),
    ];
  }

  static Map<String, dynamic> _circlesJson(MapScene s) => _collection([
    for (final c in s.circles)
      _feature(_polygon(circleRing(c.center, c.radiusM)), {
        'color': _hex(c.color),
      }),
  ]);

  /// The faces the map has a picture of, by their image name.
  final _faces = <(PinFace, Color), String>{};
  final _drawingFaces = <(PinFace, Color)>{};
  var _faceCount = 0;

  /// A picture came after its pin: the pins go to the map again.
  var _newFace = false;

  /// Draws the pictures [scene] needs and the map does not have. The dot shows
  /// until then, and stays when a picture fails.
  void _drawFaces(MapScene scene) {
    for (final p in scene.pins) {
      final face = p.face;
      if (face == null) continue;
      final key = (face, p.color);
      if (_faces.containsKey(key) || !_drawingFaces.add(key)) continue;
      unawaited(_drawFace(key));
    }
  }

  Future<void> _drawFace((PinFace, Color) key) async {
    try {
      final png = await drawPinImage(key.$1, key.$2);
      final map = _map;
      if (map == null || !mounted) return;
      final name = 'vp-face-${_faceCount++}';
      await map.addImage(name, png, false, kPinImageRatio);
      _faces[key] = name;
      _newFace = true;
      if (_ready && mounted) await _refresh.run(widget.scene);
    } on Object catch (e) {
      debugPrint('map pin picture failed: ${e.runtimeType}');
    }
  }

  Map<String, dynamic> _pinsJson(List<ScenePin> pins) => _collection([
    for (final p in pins)
      _feature(
        {'type': 'Point', 'coordinates': _pt(p.at)},
        {
          'id': p.id,
          'label': p.label,
          'color': _hex(p.color),
          'style': p.style.name,
          'face': ?_faces[(p.face, p.color)],
          if (p.headingDeg != null) ...{
            'heading': p.headingDeg,
            'beam': ?_beams[p.color],
          },
        },
      ),
  ]);

  /// The pictures of the way the phone points, by colour.
  final _beams = <Color, String>{};

  /// Draws the beams [scene] needs; without one the dot still shows.
  Future<void> _drawBeams(MapScene scene) async {
    for (final p in scene.gpsPins) {
      if (p.headingDeg == null || _beams.containsKey(p.color)) continue;
      try {
        final name = 'vp-beam-${_beams.length}';
        await _map!.addImage(
          name,
          await drawHeadingBeam(p.color),
          false,
          kPinImageRatio,
        );
        _beams[p.color] = name;
      } on Object catch (e) {
        debugPrint('map heading picture failed: ${e.runtimeType}');
      }
    }
  }

  /// The blocks, and a 6 m square around each pin that has an
  /// [ScenePin.extrudeM].
  static Map<String, dynamic> _extrudeJson(MapScene s) => _collection([
    for (final b in s.blocks)
      _feature(_polygon(b.ring), {
        'b': b.baseM,
        'h': b.heightM,
        'color': _hex(b.color),
      }),
    for (final p in s.pins)
      if (p.extrudeM != null)
        _feature(_polygon(_square(p.at, 3)), {
          'b': 0,
          'h': p.extrudeM,
          'color': _hex(p.color),
        }),
  ]);

  Future<void> _onStyleLoaded() async {
    final map = _map;
    if (map == null || _failed || _ready) return;
    _styleTimer?.cancel();
    final scene = widget.scene;
    try {
      await map.addSource(
        _dem,
        RasterDemSourceProperties(
          tiles: [widget.demTileUrl],
          encoding: 'terrarium',
          tileSize: 256,
        ),
      );
      // Under the buildings: on top it leaves grey stains on their walls.
      final ground = (await map.getLayerIds()).contains(_baseBuildings);
      await map.addHillshadeLayer(
        _dem,
        _hillshade,
        HillshadeLayerProperties(
          hillshadeExaggeration: 0.5,
          visibility: scene.hillshade ? 'visible' : 'none',
        ),
        belowLayerId: ground ? _baseBuildings : null,
      );
      await _addAreas(map, _areas, scene.areas);
      await map.addGeoJsonSource(_circles, _circlesJson(scene));
      await map.addFillLayer(
        _circles,
        'vp-circles-fill',
        const FillLayerProperties(
          fillColor: ['get', 'color'],
          fillOpacity: 0.15,
        ),
        enableInteraction: false,
      );
      await _addLines(map, _lines, scene.lines);
      await map.addGeoJsonSource(_extrude, _extrudeJson(scene));
      await map.addFillExtrusionLayer(
        _extrude,
        'vp-extrude',
        const FillExtrusionLayerProperties(
          fillExtrusionBase: ['get', 'b'],
          fillExtrusionHeight: ['get', 'h'],
          fillExtrusionColor: ['get', 'color'],
          fillExtrusionOpacity: 0.85,
        ),
        enableInteraction: false,
      );
      await _addPins(scene);
      await _addGps(scene);
    } catch (_) {
      _fail();
      return;
    }
    _ready = true;
    _drawn = scene;
    await _fit(widget.initial, const EdgeInsets.all(48));
    if (scene.tilted) await _tilt(true);
    // The scene may have changed while the style was loading.
    if (mounted && widget.scene != scene) await _refresh.run(widget.scene);
    if (mounted) _drawFaces(widget.scene);
    unawaited(_addBuildings(map));
    await _idle();
  }

  /// Our buildings, trees and landmarks go where the base map's buildings are.
  /// Those are hidden in the cities last, so a failure leaves the map as it was.
  Future<void> _addBuildings(MapLibreMapController map) async {
    const base = [
      'coalesce',
      ['get', 'b'],
      0,
    ];
    try {
      final b = await widget.buildings?.call();
      if (b == null || !mounted) return;
      for (final c in b.cities) {
        final source = 'b3d-${c.id}';
        await map.addSource(
          source,
          VectorSourceProperties(
            tiles: [c.tiles],
            bounds: c.bounds,
            minzoom: b.minZoom,
            maxzoom: b.maxZoom,
          ),
        );
        await map.addFillExtrusionLayer(
          source,
          'b3d-building-${c.id}',
          const FillExtrusionLayerProperties(
            fillExtrusionBase: base,
            fillExtrusionHeight: ['get', 'h'],
            fillExtrusionColor: kBuildingColor,
            fillExtrusionOpacity: 0.96,
          ),
          sourceLayer: 'building',
          minzoom: b.minZoom,
          belowLayerId: _baseBuildings,
          enableInteraction: false,
        );
        await map.addFillExtrusionLayer(
          source,
          'b3d-tree-${c.id}',
          const FillExtrusionLayerProperties(
            fillExtrusionBase: base,
            fillExtrusionHeight: ['get', 'h'],
            fillExtrusionColor: kTreeColor,
          ),
          sourceLayer: 'tree',
          minzoom: 16,
          belowLayerId: _baseBuildings,
          enableInteraction: false,
        );
      }
      await map.setLayerFilter(_baseBuildings, b.outsideFilter);
    } on Object catch (e) {
      debugPrint('map 3d: $e');
    }
  }

  Future<void> _addPins(MapScene scene) async {
    final map = _map!;
    await map.addSource(
      _pins,
      GeojsonSourceProperties(
        data: _pinsJson(scene.placePins),
        cluster: scene.clusterPins,
        clusterRadius: 40,
        clusterMaxZoom: 17,
      ),
    );
    final single = [
      '!',
      ['has', 'point_count'],
    ];
    await map.addCircleLayer(
      _pins,
      'vp-cluster',
      CircleLayerProperties(
        circleRadius: 18,
        circleColor: _hex(AppColors.accent),
        circleStrokeWidth: 2,
        circleStrokeColor: _hex(AppColors.surface),
      ),
      filter: ['has', 'point_count'],
    );
    await map.addSymbolLayer(
      _pins,
      'vp-cluster-count',
      SymbolLayerProperties(
        textField: ['get', 'point_count_abbreviated'],
        textFont: _font,
        textSize: 13,
        textColor: _hex(AppColors.accentForeground),
        textAllowOverlap: true,
      ),
      filter: ['has', 'point_count'],
      enableInteraction: false,
    );
    await map.addCircleLayer(
      _pins,
      'vp-pin',
      CircleLayerProperties(
        circleRadius: 9,
        circleColor: ['get', 'color'],
        circleOpacity: [
          'case',
          [
            '==',
            ['get', 'style'],
            'dimmed',
          ],
          0.45,
          1,
        ],
        circleStrokeWidth: [
          'case',
          [
            '==',
            ['get', 'style'],
            'draft',
          ],
          3,
          2,
        ],
        circleStrokeColor: [
          'case',
          [
            '==',
            ['get', 'style'],
            'draft',
          ],
          _hex(AppColors.warning),
          _hex(AppColors.surface),
        ],
      ),
      filter: single,
    );
    await map.addSymbolLayer(
      _pins,
      'vp-pin-face',
      const SymbolLayerProperties(
        iconImage: ['get', 'face'],
        // People stay on the map however close they stand.
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
      filter: ['has', 'face'],
    );
    await map.addSymbolLayer(
      _pins,
      'vp-pin-label',
      SymbolLayerProperties(
        textField: ['get', 'label'],
        textFont: _font,
        textSize: 12,
        textMaxWidth: 10,
        // Under the dot, or under the larger picture.
        textOffset: [
          'case',
          ['has', 'face'],
          [
            'literal',
            [0, 2],
          ],
          [
            'literal',
            [0, 1.4],
          ],
        ],
        textAnchor: 'top',
        textColor: _hex(AppColors.foreground),
        textHaloColor: _hex(AppColors.background),
        textHaloWidth: 1.5,
      ),
      filter: single,
    );
  }

  /// The user's own position in its own source: a cluster would swallow it, and
  /// it moves without the pins being sent again. Takes no taps, so a viewpoint
  /// under it can be opened.
  Future<void> _addGps(MapScene scene) async {
    final map = _map!;
    await _drawBeams(scene);
    await map.addGeoJsonSource(_gps, _pinsJson(scene.gpsPins));
    await map.addSymbolLayer(
      _gps,
      'vp-gps-beam',
      const SymbolLayerProperties(
        iconImage: ['get', 'beam'],
        iconRotate: ['get', 'heading'],
        // Turns and tilts with the map, so it keeps pointing the right way.
        iconRotationAlignment: 'map',
        iconPitchAlignment: 'map',
        iconAllowOverlap: true,
        iconIgnorePlacement: true,
      ),
      filter: ['has', 'beam'],
      enableInteraction: false,
    );
    await map.addCircleLayer(
      _gps,
      'vp-gps-dot',
      CircleLayerProperties(
        circleRadius: 9,
        circleColor: ['get', 'color'],
        circleStrokeWidth: 2,
        circleStrokeColor: _hex(AppColors.surface),
      ),
      enableInteraction: false,
    );
    await map.addSymbolLayer(
      _gps,
      'vp-gps-label',
      SymbolLayerProperties(
        textField: ['get', 'label'],
        textFont: _font,
        textSize: 12,
        textMaxWidth: 10,
        textOffset: [
          'literal',
          [0, 1.4],
        ],
        textAnchor: 'top',
        textColor: _hex(AppColors.foreground),
        textHaloColor: _hex(AppColors.background),
        textHaloWidth: 1.5,
      ),
      enableInteraction: false,
    );
  }

  @override
  void didUpdateWidget(_MapLibreScene old) {
    super.didUpdateWidget(old);
    if (!_ready || old.scene == widget.scene) return;
    unawaited(_refresh.run(widget.scene));
  }

  late final _refresh = LatestRunner<MapScene>(_draw);

  /// What the map shows; null while drawing, so after a failed draw the next
  /// one sends everything again.
  MapScene? _drawn;

  Future<void> _draw(MapScene scene) async {
    final map = _map;
    if (map == null || !mounted) return;
    final old = _drawn;
    _drawn = null;
    final changed = scene.changedFrom(old);
    if (scene.clusterPins != _clustered) {
      for (final id in _pinLayers) {
        await map.removeLayer(id);
      }
      await map.removeSource(_pins);
      await _addPins(scene);
      _clustered = scene.clusterPins;
    } else if (_newFace || changed.contains(SceneLayer.pins)) {
      _newFace = false;
      await map.setGeoJsonSource(_pins, _pinsJson(scene.placePins));
    }
    if (changed.contains(SceneLayer.gps)) {
      await _drawBeams(scene);
      await map.setGeoJsonSource(_gps, _pinsJson(scene.gpsPins));
    }
    if (changed.contains(SceneLayer.areas)) {
      await map.setGeoJsonSource(_areas, _areasJson(scene.areas));
    }
    if (changed.contains(SceneLayer.lines)) {
      await map.setGeoJsonSource(_lines, _linesJson(scene.lines));
    }
    if (changed.contains(SceneLayer.circles)) {
      await map.setGeoJsonSource(_circles, _circlesJson(scene));
    }
    if (changed.contains(SceneLayer.blocks)) {
      await map.setGeoJsonSource(_extrude, _extrudeJson(scene));
    }
    if (scene.hillshade != old?.hillshade) {
      await map.setLayerVisibility(_hillshade, scene.hillshade);
    }
    _drawn = scene;
    _drawFaces(scene);
    if (scene.tilted != _tilted) await _tilt(scene.tilted);
  }

  /// Tilts the camera, or levels it and turns north up again (the user may
  /// have turned it by hand).
  Future<void> _tilt(bool tilted) async {
    final map = _map;
    if (map == null) return;
    _tilted = tilted;
    final here = map.cameraPosition;
    await map.animateCamera(
      tilted || here == null
          ? CameraUpdate.tiltTo(tilted ? 60 : 0)
          : CameraUpdate.newCameraPosition(
              CameraPosition(target: here.target, zoom: here.zoom),
            ),
    );
  }

  Future<void> _fit(GeoBounds b, EdgeInsets padding) async {
    final map = _map;
    if (map == null) return;
    await map.moveCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(b.south, b.west),
          northeast: LatLng(b.north, b.east),
        ),
        left: padding.left,
        top: padding.top,
        right: padding.right,
        bottom: padding.bottom,
      ),
    );
  }

  void _move(MapCamera c) => unawaited(
    _map?.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(c.lat, c.lng), c.zoom),
    ),
  );

  void _panTo(MapPoint at) => unawaited(
    _map?.animateCamera(CameraUpdate.newLatLng(LatLng(at.lat, at.lng))),
  );

  MapPoint? _centre() {
    final t = _map?.cameraPosition?.target;
    return t == null ? null : MapPoint(lat: t.latitude, lng: t.longitude);
  }

  Future<void> _zoomIn(MapPoint at) async {
    final map = _map;
    if (map == null) return;
    final here = _map?.cameraPosition?.zoom ?? 14;
    var zoom = here + 2;
    try {
      final screen = await map.toScreenLocation(LatLng(at.lat, at.lng));
      final hits = await map.queryRenderedFeatures(
        math.Point(screen.x.toDouble(), screen.y.toDouble()),
        ['vp-cluster'],
        null,
      );
      final props = hits.isEmpty
          ? null
          : (hits.first as Map)['properties'] as Map?;
      final id = props?['cluster_id'];
      if (id is num) {
        zoom = (await map.getClusterExpansionZoom(_pins, id.toInt())) + 0.5;
      }
    } catch (_) {
      // Fall back to a plain zoom step.
    }
    await map.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(at.lat, at.lng), zoom),
    );
  }

  Future<void> _onClick(math.Point<double> point, LatLng at) async {
    final onTap = widget.onTap;
    if (onTap == null) return;
    final map = _map;
    MapTap tap = MapTapped(MapPoint(lat: at.latitude, lng: at.longitude));
    if (map != null && _ready) {
      try {
        final hits = await map.queryRenderedFeatures(point, _tappable, null);
        if (hits.isNotEmpty) {
          final props = (hits.first as Map)['properties'] as Map? ?? const {};
          if (props['point_count'] != null) {
            tap = ClusterTapped(MapPoint(lat: at.latitude, lng: at.longitude));
          } else if (props['id'] != null) {
            tap = PinTapped(props['id'].toString());
          }
        }
      } catch (_) {
        // The bare map tap is still reported.
      }
    }
    if (mounted) onTap(tap);
  }

  Future<void> _idle() async {
    final map = _map;
    final cb = widget.onCameraIdle;
    if (map == null || !_ready || cb == null) return;
    final region = await map.getVisibleRegion();
    final zoom = map.cameraPosition?.zoom ?? 14;
    if (!mounted) return;
    cb(
      MapViewport(
        bounds: GeoBounds(
          west: region.southwest.longitude,
          south: region.southwest.latitude,
          east: region.northeast.longitude,
          north: region.northeast.latitude,
        ),
        zoom: zoom,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.initial.center;
    final i = widget.interactive;
    return MapLibreMap(
      styleString: widget.styleUrl,
      initialCameraPosition: CameraPosition(
        target: LatLng(c.lat, c.lng),
        zoom: 14,
      ),
      trackCameraPosition: true,
      compassEnabled: false,
      rotateGesturesEnabled: i && widget.scene.tilted,
      tiltGesturesEnabled: i && widget.scene.tilted,
      scrollGesturesEnabled: i,
      zoomGesturesEnabled: i,
      attributionEnabled: true,
      attributionButtonPosition: AttributionButtonPosition.bottomRight,
      featureTapsTriggersMapClick: true,
      onMapCreated: (map) {
        _map = map;
        widget.controller?.attachScene(
          move: _move,
          fit: _fit,
          panTo: _panTo,
          zoomIn: _zoomIn,
          setTilted: _tilt,
          center: _centre,
        );
      },
      onStyleLoadedCallback: () => unawaited(_onStyleLoaded()),
      onMapClick: (p, at) => unawaited(_onClick(p, at)),
      onCameraMoveStarted: (reason) {
        if (reason == CameraMoveReason.gesture) widget.onUserMove?.call();
      },
      onCameraIdle: () => unawaited(_idle()),
    );
  }
}

/// [TilePackStore] on MapLibre's offline regions. One region per spot, its
/// metadata `{spotId, estBytes, lastUsed, complete}`. Every failure is logged
/// and swallowed: a missing pack only means the map needs the network.
class MaplibreTilePacks implements TilePackStore {
  MaplibreTilePacks(this._config, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final MapConfig _config;
  final DateTime Function() _now;
  Future<void>? _init;
  final _running = <String>{};

  /// A region may hold this many tiles (the pack budget at the average tile).
  static const tileCountLimit = kPackBudgetBytes ~/ kAvgTileBytes;

  @override
  Future<void> init() => _init ??= _initOnce();

  Future<void> _initOnce() async {
    try {
      await setMaximumAmbientCacheSize(kAmbientCacheBytes);
      await setOfflineTileCountLimit(tileCountLimit);
    } on Object catch (e) {
      debugPrint('tile packs init: $e');
    }
  }

  @override
  Future<List<TilePack>> packs() async {
    try {
      return [for (final r in await getListOfRegions()) ?_pack(r)];
    } on Object catch (e) {
      debugPrint('tile packs list: $e');
      return const [];
    }
  }

  TilePack? _pack(OfflineRegion r) {
    final m = r.metadata;
    final spotId = m['spotId'];
    if (spotId is! String) return null;
    return TilePack(
      spotId: spotId,
      regionId: r.id,
      estBytes: (m['estBytes'] as num?)?.toInt() ?? 0,
      lastUsed:
          DateTime.tryParse('${m['lastUsed']}') ??
          DateTime.fromMillisecondsSinceEpoch(0, isUtc: true),
      complete: m['complete'] == true,
      styleUrl: m['style'] as String?,
    );
  }

  Map<String, dynamic> _meta(
    String spotId,
    int estBytes, {
    required bool complete,
  }) => {
    'spotId': spotId,
    'estBytes': estBytes,
    'lastUsed': _now().toUtc().toIso8601String(),
    'complete': complete,
    'style': _config.offlineStyleUrl,
  };

  @override
  Future<void> ensurePack(String spotId, GeoBounds bounds) async {
    if (!_running.add(spotId)) return;
    var started = false;
    try {
      await init();
      final all = await packs();
      final mine = all.where((p) => p.spotId == spotId).toList();
      // A pack of another style lacks tiles this one needs. One without the
      // name is from before there was a choice.
      final done = mine
          .where(
            (p) =>
                p.complete &&
                (p.styleUrl ?? MapConfig.defaultOfflineStyleUrl) ==
                    _config.offlineStyleUrl,
          )
          .firstOrNull;
      if (done != null) {
        await updateOfflineRegionMetadata(
          done.regionId,
          _meta(spotId, done.estBytes, complete: true),
        );
        return;
      }
      // An interrupted download never resumes by itself: start it again.
      for (final p in mine) {
        if (!p.complete) await deleteOfflineRegion(p.regionId);
      }
      // One of another style still works; it goes when the new one is here.
      final outdated = [
        for (final p in mine)
          if (p.complete) p.regionId,
      ];
      final est = estimatePackBytes(bounds);
      for (final p in packsToEvict(
        [
          for (final p in all)
            if (p.spotId != spotId) p,
        ],
        keepSpotId: spotId,
        incomingBytes: est,
      )) {
        await deleteOfflineRegion(p.regionId);
      }
      final end = Completer<DownloadRegionStatus>();
      final region = await downloadOfflineRegion(
        OfflineRegionDefinition(
          bounds: LatLngBounds(
            southwest: LatLng(bounds.south, bounds.west),
            northeast: LatLng(bounds.north, bounds.east),
          ),
          mapStyleUrl: _config.offlineStyleUrl,
          minZoom: kPackMinZoom.toDouble(),
          maxZoom: kPackMaxZoom.toDouble(),
        ),
        metadata: _meta(spotId, est, complete: false),
        onEvent: (e) {
          if ((e is Success || e is Error) && !end.isCompleted) {
            end.complete(e);
          }
        },
      );
      started = true;
      unawaited(_finish(region.id, spotId, est, end.future, outdated));
    } on Object catch (e) {
      debugPrint('tile pack $spotId: $e');
    } finally {
      // A running download keeps its spot until it ends.
      if (!started) _running.remove(spotId);
    }
  }

  Future<void> _finish(
    int regionId,
    String spotId,
    int est,
    Future<DownloadRegionStatus> end,
    List<int> outdated,
  ) async {
    try {
      final e = await end;
      if (e is Success) {
        await updateOfflineRegionMetadata(
          regionId,
          _meta(spotId, est, complete: true),
        );
        for (final id in outdated) {
          await deleteOfflineRegion(id);
        }
      } else if (e is Error) {
        final code = e.cause.code;
        if (code == 'TILE_COUNT_LIMIT_EXCEEDED') {
          debugPrint('tile pack $spotId: tile count limit exceeded');
        } else if (code != 'REGION_DELETED' && code != 'REGION_REPLACED') {
          await deleteOfflineRegion(regionId);
        }
      }
    } on Object catch (e) {
      debugPrint('tile pack $spotId: $e');
    } finally {
      _running.remove(spotId);
    }
  }
}
