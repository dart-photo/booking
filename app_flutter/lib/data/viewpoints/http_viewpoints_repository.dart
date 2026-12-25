// lib/data/viewpoints/http_viewpoints_repository.dart
import 'dart:async';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_cache.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

/// Public viewpoints over `GET /v1/spots/{spotId}/viewpoints`.
class HttpViewpointsRepository implements ViewpointsRepository {
  HttpViewpointsRepository({
    required this.api,
    required this.cache,
    this.channel,
    this.now = DateTime.now,
  });

  final ApiClient api;
  final ViewpointDiskCache cache;
  final RealtimeChannel? channel;
  final DateTime Function() now;

  static const _memoryTtl = Duration(seconds: 300);

  final _memory = <String, SpotViewpoints>{};

  @override
  Stream<SpotViewpoints?> watchSpot(String spotId) async* {
    SpotViewpoints? local = _memory[spotId];
    if (local == null) {
      local = await cache.read(spotId);
      if (local != null) yield local;
    }
    var first = true;
    yield* watchQuery<SpotViewpoints?>(
      topics: ['spot:$spotId:viewpoints'],
      channel: channel,
      fetch: () {
        final useMemory = first;
        first = false;
        return _load(spotId, local, useMemory: useMemory);
      },
    );
  }

  @override
  Future<String?> spotAt(MapPoint at) async {
    final raw = await api.post(ApiPaths.spotLookup, {
      'lat': at.lat,
      'lng': at.lng,
    });
    return switch (raw) {
      {'items': [{'spotId': final String id}, ...]} => id,
      _ => null,
    };
  }

  Future<SpotViewpoints?> _load(
    String spotId,
    SpotViewpoints? local, {
    required bool useMemory,
  }) async {
    final mem = _memory[spotId];
    if (useMemory &&
        mem != null &&
        now().difference(mem.fetchedAt) < _memoryTtl) {
      return mem;
    }
    try {
      final raw = await api.get(ViewpointPaths.spotViewpoints(spotId));
      final at = now();
      final fresh = spotViewpointsFromJson(raw, at);
      _memory[spotId] = fresh;
      unawaited(cache.write(spotId, raw, fetchedAt: at));
      return fresh;
    } on ApiException catch (e) {
      if (e.status == 404) {
        _memory.remove(spotId);
        await cache.delete(spotId);
        return null;
      }
      // Offline or failing: the copy already shown stays, with no error.
      final keep = _memory[spotId] ?? local;
      if (keep != null) return keep;
      rethrow;
    }
  }
}
