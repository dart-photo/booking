// lib/data/map/city_buildings.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Landmarks and some buildings have a colour of their own, `r` marks the slabs
/// of a roof, and the rest look like the base map's (`build_map_style.py`).
const kBuildingColor = [
  'case',
  ['has', 'c'],
  ['get', 'c'],
  ['has', 'r'],
  '#D9BFA8',
  [
    'interpolate',
    ['linear'],
    ['get', 'h'],
    0,
    '#F5EEE4',
    25,
    '#EAE1D2',
    120,
    '#E5D7C0',
  ],
];

/// `t` marks a trunk.
const kTreeColor = [
  'case',
  ['has', 't'],
  '#B59B7C',
  '#A9C48D',
];

/// One city with buildings of its own (`scripts/tools/map3d`).
@immutable
class BuildingCity {
  const BuildingCity({
    required this.id,
    required this.bounds,
    required this.tiles,
  });

  final String id;

  /// West, south, east, north.
  final List<double> bounds;

  /// Tile address with `{z}`, `{x}` and `{y}`.
  final String tiles;
}

/// The 3D buildings, trees and landmarks that replace the base map's buildings
/// inside [cities].
@immutable
class CityBuildings {
  const CityBuildings({
    required this.cities,
    required this.minZoom,
    required this.maxZoom,
  });

  /// Reads `index.json`; the tile addresses in it start at [base]. Throws a
  /// [FormatException] on a file this version of the app cannot draw.
  factory CityBuildings.parse(String text, {required String base}) {
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      if (json['version'] != 1) {
        throw FormatException('version ${json['version']}');
      }
      final cities = [
        for (final c in (json['cities'] as List).cast<Map<String, dynamic>>())
          BuildingCity(
            id: c['id'] as String,
            bounds: [
              for (final v in c['bounds'] as List) (v as num).toDouble(),
            ],
            tiles: '$base/${c['tiles']}',
          ),
      ];
      if (cities.isEmpty || cities.any((c) => c.bounds.length != 4)) {
        throw const FormatException('cities');
      }
      return CityBuildings(
        cities: cities,
        minZoom: (json['minzoom'] as num).toDouble(),
        maxZoom: (json['maxzoom'] as num).toDouble(),
      );
    } on TypeError catch (e) {
      throw FormatException('city buildings: $e');
    }
  }

  final List<BuildingCity> cities;
  final double minZoom;
  final double maxZoom;

  /// Keeps the base map's buildings outside the cities only. `within` does not
  /// take polygons, so this asks for the distance to the cities' boxes.
  List<Object> get outsideFilter => [
    'all',
    // The base layer's own filter (assets/map/style.json).
    [
      '!',
      ['has', 'hide_3d'],
    ],
    [
      '>',
      [
        'distance',
        {
          'type': 'MultiPolygon',
          'coordinates': [
            for (final c in cities)
              [
                [
                  [c.bounds[0], c.bounds[1]],
                  [c.bounds[2], c.bounds[1]],
                  [c.bounds[2], c.bounds[3]],
                  [c.bounds[0], c.bounds[3]],
                  [c.bounds[0], c.bounds[1]],
                ],
              ],
          ],
        },
      ],
      0,
    ],
  ];
}

/// Finds out whether the 3D buildings can be drawn, before the base map's are
/// hidden. Null means: keep the base map as it is.
class CityBuildingsSource {
  CityBuildingsSource({
    required this._base,
    required this._prefs,
    http.Client? client,
    this.timeout = const Duration(seconds: 6),
  }) : _http = client ?? http.Client();

  static const _key = 'map3d.index';

  final String _base;
  final SharedPreferences _prefs;
  final http.Client _http;
  final Duration timeout;
  CityBuildings? _loaded;
  Future<CityBuildings?>? _loading;

  /// The answer is kept while the app runs; a failure is asked again next time.
  Future<CityBuildings?> load() async {
    if (_loaded != null) return _loaded;
    final running = _loading ??= _load();
    try {
      return _loaded = await running;
    } finally {
      _loading = null;
    }
  }

  Future<CityBuildings?> _load() async {
    final String text;
    try {
      final r = await _http
          .get(Uri.parse('$_base/index.json'))
          .timeout(timeout);
      if (r.statusCode != 200) {
        debugPrint('map 3d: ${r.statusCode}');
        return null;
      }
      text = utf8.decode(r.bodyBytes);
    } on Exception catch (e) {
      debugPrint('map 3d: ${e.runtimeType}');
      // No network: a map that was downloaded still has its tiles.
      return _saved();
    }
    try {
      final b = CityBuildings.parse(text, base: _base);
      unawaited(_prefs.setString(_key, jsonEncode([_base, text])));
      return b;
    } on FormatException catch (e) {
      debugPrint('map 3d: $e');
      return null;
    }
  }

  CityBuildings? _saved() {
    final saved = _prefs.getString(_key);
    if (saved == null) return null;
    try {
      final [base as String, text as String] = jsonDecode(saved) as List;
      return base == _base ? CityBuildings.parse(text, base: base) : null;
    } on Object catch (e) {
      debugPrint('map 3d: $e');
      return null;
    }
  }

  void close() => _http.close();
}
