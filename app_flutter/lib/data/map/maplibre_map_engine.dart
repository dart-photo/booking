// lib/data/map/maplibre_map_engine.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';

/// [MapEngine] on `maplibre_gl` with OpenFreeMap vector tiles (owner,
/// 2026-12-12: no API key, no tile contract). The only file that imports the
/// SDK. The attribution text is drawn by the screen (`s2913_attr`), so the
/// SDK's own button stays off. Native MapLibre keeps its ambient tile cache;
/// when tiles fail the map is blank but the layer and markers still work.
class MapLibreMapEngine implements MapEngine {
  const MapLibreMapEngine({
    this.styleUrl = openFreeMapStyle,
    this.styleTimeout = const Duration(seconds: 12),
  });

  static const openFreeMapStyle = 'https://tiles.openfreemap.org/styles/liberty';

  final String styleUrl;

  /// A style that has not loaded by then counts as a tile failure.
  final Duration styleTimeout;

  @override
  Widget heatmap({
    required MapCamera initialCamera,
    required List<WeightedPoint> points,
    required HeatStyle style,
    required ValueChanged<MapViewport> onCameraIdle,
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
  final List<MapMarker> markers;
  final MapEngineController? controller;

  @override
  State<_MapLibreHeatmap> createState() => _MapLibreHeatmapState();
}

class _MapLibreHeatmapState extends State<_MapLibreHeatmap> {
  static const _source = 'checkin-heat';
  static const _layer = 'checkin-heat-layer';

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
    if (!identical(old.markers, widget.markers)) unawaited(_placeMarkers());
  }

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
      _marks = [
        for (final p in points) Offset(p.x.toDouble(), p.y.toDouble()),
      ];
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

  static String _hex(Color c) =>
      '#${[c.r, c.g, c.b].map((v) => (v * 255).round().toRadixString(16).padLeft(2, '0')).join()}';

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
      _marks = [
        for (final p in points) Offset(p.x.toDouble(), p.y.toDouble()),
      ];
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
