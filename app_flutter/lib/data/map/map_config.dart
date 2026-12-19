// lib/data/map/map_config.dart
import 'package:flutter/foundation.dart';

/// Where the scene map gets its tiles. Set at build time with
/// `--dart-define=MAP_STYLE_URL=…` and `--dart-define=MAP_DEM_URL=…`.
@immutable
class MapConfig {
  const MapConfig({required this.styleUrl, required this.demTileUrl});

  static const defaultStyleUrl = 'https://tiles.openfreemap.org/styles/liberty';
  static const defaultDemTileUrl =
      'https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png';

  /// Empty [style] / [dem] mean the defaults. Release builds need https; the
  /// DEM template needs `{z}`, `{x}` and `{y}`.
  factory MapConfig.parse({
    String style = '',
    String dem = '',
    bool releaseMode = kReleaseMode,
  }) {
    final styleUrl = style.isEmpty ? defaultStyleUrl : style;
    final demUrl = dem.isEmpty ? defaultDemTileUrl : dem;
    for (final (name, value) in [
      ('MAP_STYLE_URL', styleUrl),
      ('MAP_DEM_URL', demUrl),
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
    return MapConfig(styleUrl: styleUrl, demTileUrl: demUrl);
  }

  factory MapConfig.fromEnvironment() => MapConfig.parse(
    style: const String.fromEnvironment('MAP_STYLE_URL'),
    dem: const String.fromEnvironment('MAP_DEM_URL'),
  );

  final String styleUrl;
  final String demTileUrl;
}
