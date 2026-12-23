// lib/data/content/http_photographer_repository.dart
import 'package:photobooking/core/vn_time.dart';
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// The recommender pool limit (`candidates`), as the port documents.
const kCandidatesMax = 200;

/// A `PhotographerSummary` of the API; null when it has no id.
PhotographerSummary? photographerSummaryFromJson(Object? json) {
  if (json is! Map) return null;
  final m = json.cast<String, dynamic>();
  final id = m['id'];
  if (id is! String) return null;
  List<String> strings(Object? v) => [
    for (final x in (v is List ? v : const []))
      if (x is String) x,
  ];
  double? num_(Object? v) => v is num ? v.toDouble() : null;
  int int_(Object? v) => v is num ? v.toInt() : 0;
  return PhotographerSummary(
    id: id,
    displayName: m['displayName'] as String? ?? '',
    avatarUrl: m['avatarUrl'] as String?,
    coverUrl: m['coverUrl'] as String?,
    verified: m['verified'] == true,
    businessVerified: m['businessVerified'] == true,
    acceptingOrders: m['acceptingOrders'] == true,
    specialtyIds: strings(m['specialtyIds']),
    styleIds: strings(m['styleIds']),
    areaLabel: m['areaLabel'] as String?,
    lat: num_(m['lat']),
    lng: num_(m['lng']),
    reviewCount: int_(m['reviewCount']),
    tomatoCount: int_(m['tomatoCount']),
    brickCount: int_(m['brickCount']),
    tomatoPct: int_(m['tomatoPct']),
    score: num_(m['score']) ?? 0,
    completedCount: int_(m['completedCount']),
    responseMinutes: m['responseMinutes'] is num
        ? (m['responseMinutes'] as num).toInt()
        : null,
    acceptanceRatePct: m['acceptanceRatePct'] is num
        ? (m['acceptanceRatePct'] as num).toInt()
        : null,
    startingPriceVnd: m['startingPriceVnd'] is num
        ? (m['startingPriceVnd'] as num).toInt()
        : null,
    hasDayPricing: m['hasDayPricing'] == true,
    nextFreeDate: m['nextFreeDate'] as String?,
    createdAt: m['createdAt'] is String
        ? DateTime.tryParse(m['createdAt'] as String)?.toUtc()
        : null,
    providerType: ProviderType.fromCode(m['providerType']),
    approvedAwardCount: int_(m['approvedAwardCount']),
    studioDistrict: m['studioDistrict'] as String?,
    hiddenFromDiscovery: m['hiddenFromDiscovery'] == true,
    deletionPending: m['deletionPending'] == true,
    studioId: m['studioId'] as String?,
    memberCount: int_(m['memberCount']),
    assignableMembers: m['assignableMembers'] is num
        ? (m['assignableMembers'] as num).toInt()
        : null,
  );
}

/// `PhotographerRepository` over the API (#52). [geohash6] gives the current
/// search cell; the origin leaves the device only as that cell (privacy rule),
/// never as coordinates. `membersOf` is studios (be#54): empty until then.
class HttpPhotographerRepository implements PhotographerRepository {
  HttpPhotographerRepository(this._api, {this.geohash6});
  final ApiClient _api;

  /// The current search cell (`ExploreOrigin.geohash6`); null or short = none.
  final String? Function()? geohash6;

  List<PhotographerSummary> _list(Object? json) => [
    for (final i
        in (json is Map && json['items'] is List
            ? json['items'] as List
            : const []))
      ?photographerSummaryFromJson(i),
  ];

  @override
  Future<Map<String, PhotographerSummary>> summaries(
    Iterable<String> ids,
  ) async {
    final wanted = ids.where(canName).toSet().toList();
    final out = <String, PhotographerSummary>{};
    for (var i = 0; i < wanted.length; i += kIdsPerRequest) {
      final end = i + kIdsPerRequest > wanted.length
          ? wanted.length
          : i + kIdsPerRequest;
      final json = await _api.get(
        ApiPaths.photographerSummaries,
        query: {'ids': wanted.sublist(i, end).join(',')},
      );
      for (final s in _list(json)) {
        out[s.id] = s;
      }
    }
    return out;
  }

  @override
  Future<List<PhotographerSummary>> freeThisWeek({
    required DateTime now,
    int limit = 12,
  }) async {
    final from = vnDateKey(now);
    final to = vnDateKey(now.add(const Duration(days: 7)));
    return _list(
      await _api.get(
        ApiPaths.freeThisWeek,
        query: {'from': from, 'to': to, 'limit': '${clampPageSize(limit)}'},
      ),
    );
  }

  @override
  Future<List<PhotographerSummary>> candidates({int limit = 200}) async {
    final cell = geohash6?.call();
    return _list(
      await _api.get(
        ApiPaths.candidates,
        query: {
          if (cell != null && cell.length == 6) 'geohash6': cell,
          'limit': '${clampPageSize(limit, kCandidatesMax)}',
        },
      ),
    );
  }

  @override
  Future<List<PhotographerSummary>> membersOf(
    String studioId, {
    int limit = 10,
  }) async => const [];
}
