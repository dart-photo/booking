// lib/data/map/map_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/map/map_config.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/maplibre_map_engine.dart';

final mapEngineProvider = Provider<MapEngine>(
  (ref) => MapLibreMapEngine.fromConfig(MapConfig.fromEnvironment()),
);
