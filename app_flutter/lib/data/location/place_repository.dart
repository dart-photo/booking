/// What a place suggestion points at: a curated hot place or a photo spot.
enum PlaceKind {
  hotPlace('hot_place'),
  spot('spot');

  const PlaceKind(this.wire);
  final String wire;

  static PlaceKind? fromWire(Object? v) {
    for (final k in values) {
      if (k.wire == v) return k;
    }
    return null;
  }
}

/// One entry of the place field's suggestions (be#66 `PlaceSuggestion`).
class PlaceSuggestion {
  const PlaceSuggestion({
    required this.kind,
    required this.id,
    required this.name,
    required this.areaCode,
    required this.areaName,
    required this.placeKind,
    required this.lat,
    required this.lng,
    required this.coverUrl,
    required this.recent,
  });

  final PlaceKind kind;
  final String id;
  final String name;
  final String areaCode;
  final String areaName;

  /// Hot place kind (`old_quarter`, `park`, `beach`, …); `other` for a spot.
  final String placeKind;
  final double lat;
  final double lng;
  final String? coverUrl;

  /// The caller picked it before.
  final bool recent;
}

abstract class PlaceRepository {
  /// Places for a place field: with an empty [q] the caller's recent picks and
  /// the places of [areaCode]; otherwise those matching [q]. [geohash6] only
  /// orders by distance; coordinates are never sent.
  Future<List<PlaceSuggestion>> suggest({
    String q = '',
    String? areaCode,
    String? geohash6,
    int limit = 10,
  });

  /// Remembers that the caller picked a place.
  Future<void> touchRecent(PlaceKind kind, String id);
}
