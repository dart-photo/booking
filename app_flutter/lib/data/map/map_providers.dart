// lib/data/map/map_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/map/map_config.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/maplibre_map_engine.dart';
import 'package:photobooking/data/map/tile_packs.dart';

final mapEngineProvider = Provider<MapEngine>(
  (ref) => MapLibreMapEngine.fromConfig(MapConfig.fromEnvironment()),
);

/// Offline tiles of the spots a collector opened (internal mode only).
final tilePackStoreProvider = Provider<TilePackStore>((ref) {
  final store = MaplibreTilePacks(MapConfig.fromEnvironment());
  unawaited(store.init());
  return store;
});
