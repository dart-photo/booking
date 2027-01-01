// lib/data/map/map_config.dart
import 'package:flutter/foundation.dart';

/// Where the scene map gets its tiles. Set at build time with
/// `--dart-define=MAP_STYLE_URL=…`, `--dart-define=MAP_DEM_URL=…` and
/// `--dart-define=MAP_3D_URL=…`.
@immutable
class MapConfig {
  const MapConfig({
    required this.styleUrl,
    required this.demTileUrl,
    this.buildingsUrl = '',
  });

  /// The app's own look (`scripts/tools/build_map_style.py`), on OpenFreeMap's
  /// tiles, icons and fonts.
  static const defaultStyleUrl = 'assets/map/style.json';

  /// The style [defaultStyleUrl] is made from. Offline regions take only a web
  /// address; both styles need the same tiles, icons and fonts.
  static const defaultOfflineStyleUrl =
      'https://tiles.openfreemap.org/styles/liberty';
  static const defaultDemTileUrl =
      'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png';

  /// Empty [style] / [dem] mean the defaults, an empty [buildings] means no 3D
  /// buildings of our own. Release builds need https; the DEM template needs
  /// `{z}`, `{x}` and `{y}`.
  factory MapConfig.parse({
    String style = '',
    String dem = '',
    String buildings = '',
    bool releaseMode = kReleaseMode,
  }) {
    final styleUrl = style.isEmpty ? defaultStyleUrl : style;
    final demUrl = dem.isEmpty ? defaultDemTileUrl : dem;
    for (final (name, value) in [
      if (style.isNotEmpty) ('MAP_STYLE_URL', styleUrl),
      ('MAP_DEM_URL', demUrl),
      if (buildings.isNotEmpty) ('MAP_3D_URL', buildings),
    ]) {
      final uri = Uri.tryParse(value);
      final ok =
          uri != null &&
          (uri.isScheme('http') || uri.isScheme('https')) &&
          uri.host.isNotEmpty;
      if (!ok) {
        throw ArgumentError.value(value, name, 'must be an http(s) URL');
      }
      if (releaseMode && !uri.isScheme('https')) {
        throw ArgumentError.value(value, name, 'release builds need https');
      }
    }
    for (final token in const ['{z}', '{x}', '{y}']) {
      if (!demUrl.contains(token)) {
        throw ArgumentError.value(demUrl, 'MAP_DEM_URL', 'needs $token');
      }
    }
    return MapConfig(
      styleUrl: styleUrl,
      demTileUrl: demUrl,
      buildingsUrl: buildings.replaceFirst(RegExp(r'/+$'), ''),
    );
  }

  factory MapConfig.fromEnvironment() => MapConfig.parse(
    style: const String.fromEnvironment('MAP_STYLE_URL'),
    dem: const String.fromEnvironment('MAP_DEM_URL'),
    buildings: const String.fromEnvironment('MAP_3D_URL'),
  );

  /// The style address an offline region downloads for. The one beside the 3D
  /// buildings names their tiles too.
  String get offlineStyleUrl => styleUrl != defaultStyleUrl
      ? styleUrl
      : buildingsUrl.isEmpty
      ? defaultOfflineStyleUrl
      : '$buildingsUrl/offline-style.json';

  final String styleUrl;
  final String demTileUrl;

  /// The folder with the 3D buildings of the big cities (`scripts/tools/map3d`),
  /// empty when the build has none.
  final String buildingsUrl;
}
