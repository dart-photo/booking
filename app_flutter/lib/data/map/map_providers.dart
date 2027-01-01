// lib/data/map/map_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/map/city_buildings.dart';
import 'package:photobooking/data/map/map_config.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/maplibre_map_engine.dart';
import 'package:photobooking/data/map/tile_packs.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';

final mapConfigProvider = Provider<MapConfig>(
  (ref) => MapConfig.fromEnvironment(),
);

final mapEngineProvider = Provider<MapEngine>((ref) {
  final config = ref.watch(mapConfigProvider);
  if (config.buildingsUrl.isEmpty) return MapLibreMapEngine.fromConfig(config);
  final buildings = CityBuildingsSource(
    base: config.buildingsUrl,
    prefs: ref.watch(sharedPreferencesProvider),
  );
  ref.onDispose(buildings.close);
  return MapLibreMapEngine.fromConfig(config, buildings: buildings.load);
});

/// Offline tiles of the spots a collector opened (internal mode only).
final tilePackStoreProvider = Provider<TilePackStore>((ref) {
  final store = MaplibreTilePacks(ref.watch(mapConfigProvider));
  unawaited(store.init());
  return store;
});
