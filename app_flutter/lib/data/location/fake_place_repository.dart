import 'package:photobooking/core/text_fold.dart';
import 'package:photobooking/data/location/place_repository.dart';

/// In-memory [PlaceRepository] for tests and the contract suite.
class FakePlaceRepository implements PlaceRepository {
  FakePlaceRepository([List<PlaceSuggestion>? places])
    : places = places ?? fakeSeedPlaces;

  final List<PlaceSuggestion> places;

  /// Every `suggest` call, for "one request per pause" checks.
  final calls = <({String q, String? areaCode})>[];

  /// Picks reported through [touchRecent].
  final touched = <(PlaceKind, String)>[];

  @override
  Future<List<PlaceSuggestion>> suggest({
    String q = '',
    String? areaCode,
    String? geohash6,
    int limit = 10,
  }) async {
    calls.add((q: q, areaCode: areaCode));
    final f = foldVietnamese(q.trim());
    final hits = [
      for (final p in places)
        if ((areaCode == null || p.areaCode == areaCode) &&
            (f.isEmpty || foldVietnamese(p.name).contains(f)))
          p,
    ];
    hits.sort((a, b) => (b.recent ? 1 : 0) - (a.recent ? 1 : 0));
    return hits.take(limit).toList();
  }

  @override
  Future<void> touchRecent(PlaceKind kind, String id) async {
    touched.add((kind, id));
  }
}

PlaceSuggestion _p(
  String id,
  String name,
  String areaCode,
  String areaName, {
  bool recent = false,
}) => PlaceSuggestion(
  kind: PlaceKind.hotPlace,
  id: id,
  name: name,
  areaCode: areaCode,
  areaName: areaName,
  placeKind: 'park',
  lat: 21.0285,
  lng: 105.8523,
  coverUrl: null,
  recent: recent,
);

final fakeSeedPlaces = <PlaceSuggestion>[
  _p('ho-guom', 'Hồ Gươm', 'hn', 'Hà Nội'),
  _p('pho-co', 'Phố cổ Hà Nội', 'hn', 'Hà Nội'),
  _p('bui-vien', 'Phố đi bộ Bùi Viện', 'hcm', 'TP. Hồ Chí Minh'),
];
