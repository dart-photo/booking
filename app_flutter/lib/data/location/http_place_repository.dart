import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/location/place_repository.dart';

/// [PlaceRepository] over `GET /v1/places/suggest` and
/// `PUT /v1/me/recent-places/{kind}/{placeId}` (be#66).
class HttpPlaceRepository implements PlaceRepository {
  HttpPlaceRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<PlaceSuggestion>> suggest({
    String q = '',
    String? areaCode,
    String? geohash6,
    int limit = 10,
  }) async {
    final body = await _api.get(
      ApiPaths.placeSuggest,
      query: {
        if (q.trim().isNotEmpty) 'q': q.trim(),
        'areaCode': ?areaCode,
        'geohash6': ?geohash6,
        'limit': '$limit',
      },
    );
    final items = body is Map<String, Object?> ? body['items'] : null;
    if (items is! List) throw const ApiException(200, ApiException.malformed);
    return [for (final i in items) _parse(i)];
  }

  @override
  Future<void> touchRecent(PlaceKind kind, String id) async {
    await _api.put(ApiPaths.recentPlace(kind.wire, id), const {});
  }

  PlaceSuggestion _parse(Object? json) {
    try {
      final m = json! as Map<String, Object?>;
      return PlaceSuggestion(
        kind: PlaceKind.fromWire(m['kind'])!,
        id: m['id']! as String,
        name: m['name']! as String,
        areaCode: m['areaCode']! as String,
        areaName: m['areaName']! as String,
        placeKind: m['placeKind']! as String,
        lat: (m['lat']! as num).toDouble(),
        lng: (m['lng']! as num).toDouble(),
        coverUrl: m['coverUrl'] as String?,
        recent: m['recent']! as bool,
      );
    } on Object {
      throw const ApiException(200, ApiException.malformed);
    }
  }
}
