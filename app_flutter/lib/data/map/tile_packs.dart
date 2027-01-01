// lib/data/map/tile_packs.dart
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:photobooking/data/map/geo.dart';

/// Offline map budget of the collector app: packs plus MapLibre's ambient
/// cache stay under this (S29, constraints: "200 MB total").
const kTileBudgetBytes = 200 * 1024 * 1024;

/// The part of [kTileBudgetBytes] the ambient (browsing) cache may use.
const kAmbientCacheBytes = 50 * 1024 * 1024;

/// Average size of one vector tile, for the estimate before a download.
const kAvgTileBytes = 40 * 1024;

/// Zoom range of a spot's pack.
const kPackMinZoom = 12;
const kPackMaxZoom = 17;

/// What the packs may hold on their own.
const kPackBudgetBytes = kTileBudgetBytes - kAmbientCacheBytes;

/// One downloaded (or downloading) region of the map, for one spot.
@immutable
class TilePack {
  const TilePack({
    required this.spotId,
    required this.regionId,
    required this.estBytes,
    required this.lastUsed,
    required this.complete,
    this.styleUrl,
  });

  final String spotId;
  final int regionId;
  final int estBytes;
  final DateTime lastUsed;
  final bool complete;

  /// The style it was downloaded for; null in packs of older app versions.
  final String? styleUrl;
}

/// Number of Web-Mercator tiles that cover [b], summed over the zooms
/// [minZoom]..[maxZoom].
int tilesIn(GeoBounds b, {required int minZoom, required int maxZoom}) {
  var total = 0;
  for (var z = minZoom; z <= maxZoom; z++) {
    final n = 1 << z;
    final x0 = _tileX(b.west, n), x1 = _tileX(b.east, n);
    final y0 = _tileY(b.north, n), y1 = _tileY(b.south, n);
    total += (x1 - x0 + 1) * (y1 - y0 + 1);
  }
  return total;
}

int _tileX(double lng, int n) =>
    (((lng + 180) / 360) * n).floor().clamp(0, n - 1);

int _tileY(double lat, int n) {
  final rad = lat.clamp(-85.0511, 85.0511) * math.pi / 180;
  final y = (1 - math.log(math.tan(rad) + 1 / math.cos(rad)) / math.pi) / 2;
  return (y * n).floor().clamp(0, n - 1);
}

/// Bytes a pack of [b] is expected to take.
int estimatePackBytes(
  GeoBounds b, {
  int minZoom = kPackMinZoom,
  int maxZoom = kPackMaxZoom,
}) => tilesIn(b, minZoom: minZoom, maxZoom: maxZoom) * kAvgTileBytes;

/// The packs to delete so that [packs] plus [incomingBytes] fit [budget]:
/// the least recently opened first, never the pack of [keepSpotId].
List<TilePack> packsToEvict(
  List<TilePack> packs, {
  required String keepSpotId,
  required int incomingBytes,
  int budget = kPackBudgetBytes,
}) {
  var total = incomingBytes + packs.fold<int>(0, (s, p) => s + p.estBytes);
  final candidates = [
    for (final p in packs)
      if (p.spotId != keepSpotId) p,
  ]..sort((a, b) => a.lastUsed.compareTo(b.lastUsed));
  final out = <TilePack>[];
  for (final p in candidates) {
    if (total <= budget) break;
    out.add(p);
    total -= p.estBytes;
  }
  return out;
}

/// Keeps the tiles of the spots a collector opened for offline use.
abstract interface class TilePackStore {
  /// Sets the ambient cache size and the tile count limit.
  Future<void> init();

  /// Marks the pack of [spotId] as used now, or downloads it; evicts older
  /// packs when the budget would be exceeded. Never throws.
  Future<void> ensurePack(String spotId, GeoBounds bounds);

  Future<List<TilePack>> packs();
}
