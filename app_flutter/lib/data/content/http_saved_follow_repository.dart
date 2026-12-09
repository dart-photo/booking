// lib/data/content/http_saved_follow_repository.dart
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/saved_follow.dart';
import 'package:photobooking/data/content/saved_follow_repository.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/spots/spot.dart';

/// The realtime topic booking-be emits on when [uid] saves or unsaves a spot,
/// a photographer or a follow (`src/modules/content/http/saved_spots.ts`).
String savedTopic(String uid) => 'user:$uid:saved';

/// A `SavedSpotEntry` of the contract (be#63): a `RankingEntry` plus
/// `savedAt` and `archived`. Null without a spot id, name or save time.
SavedSpot? savedSpotFromJson(Object? json) {
  if (json is! Map) return null;
  final m = json.cast<String, dynamic>();
  final spot = spotEntryFromMap(m);
  final savedAt = m['savedAt'] is String
      ? DateTime.tryParse(m['savedAt'] as String)?.toUtc()
      : null;
  if (spot == null || savedAt == null) return null;
  return SavedSpot(
    spot: spot,
    savedAt: savedAt,
    archived: m['archived'] == true,
  );
}

/// A `SavedSpotPage` of the contract; `next` is the cursor of the next page.
MarkerPage<SavedSpot> savedSpotPageFromJson(Object? json) {
  if (json is! Map) throw const ApiException(200, ApiException.malformed);
  final items = json['items'];
  return MarkerPage(
    items: [
      if (items is List)
        for (final i in items) ?savedSpotFromJson(i),
    ],
    cursor: json['next'] is String ? json['next'] as String : null,
  );
}

/// `SavedFollowRepository` over the API (#51 social endpoints + #52 saved
/// posts). Under SELFHOSTED_REPOS=content the markers are written through the
/// API, so the lists must be read there too. The server knows the caller from
/// the token: [uid] is not sent. Photographer rows are completed into
/// summaries through [photographers] (one batched lookup per page). Saved
/// photo spots (be#63) are a page of their own, watched on [savedTopic].
class HttpSavedFollowRepository implements SavedFollowRepository {
  HttpSavedFollowRepository(
    this._api, {
    required this.photographers,
    this.channel,
  });
  final ApiClient _api;
  final PhotographerRepository photographers;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Map<String, String> _page(String? cursor, int limit) => {
    'after': ?cursor,
    'limit': '${clampPageSize(limit)}',
  };

  List<Map<String, dynamic>> _items(Object? json) => [
    for (final i
        in (json is Map && json['items'] is List
            ? json['items'] as List
            : const []))
      if (i is Map) i.cast<String, dynamic>(),
  ];

  String? _next(Object? json) =>
      json is Map && json['next'] is String ? json['next'] as String : null;

  Future<MarkerPage<PhotographerSummary>> _photographerPage(
    String path,
    String? cursor,
    int limit,
  ) async {
    final json = await _api.get(path, query: _page(cursor, limit));
    final ids = [
      for (final i in _items(json))
        if (i['photographerId'] is String) i['photographerId'] as String,
    ];
    final found = ids.isEmpty
        ? const <String, PhotographerSummary>{}
        : await photographers.summaries(ids);
    return MarkerPage(items: keepOrder(ids, found), cursor: _next(json));
  }

  @override
  Future<MarkerPage<PostSummary>> savedPosts(
    String uid, {
    String? cursor,
    int limit = 30,
  }) async {
    final page = postPageFromJson(
      await _api.get(ApiPaths.savedPosts, query: _page(cursor, limit)),
    );
    return MarkerPage(items: page.posts, cursor: page.nextCursor);
  }

  @override
  Future<MarkerPage<PhotographerSummary>> savedPhotographers(
    String uid, {
    String? cursor,
    int limit = 20,
  }) => _photographerPage(ApiPaths.savedPhotographers, cursor, limit);

  @override
  Future<MarkerPage<PhotographerSummary>> following(
    String uid, {
    String? cursor,
    int limit = 20,
  }) => _photographerPage(ApiPaths.following, cursor, limit);

  @override
  Future<MarkerPage<Follower>> followers(
    String photographerId, {
    String? cursor,
    int limit = 30,
  }) async {
    if (!canName(photographerId)) return const MarkerPage(items: []);
    final json = await _api.get(
      ApiPaths.followers(photographerId),
      query: _page(cursor, limit),
    );
    return MarkerPage(
      items: [
        for (final i in _items(json))
          if (i['userId'] is String)
            Follower(
              userId: i['userId'] as String,
              displayName: i['displayName'] as String? ?? '',
              avatarUrl: i['avatarUrl'] as String?,
              since:
                  DateTime.tryParse(i['since'] as String? ?? '')?.toUtc() ??
                  DateTime.utc(1970),
            ),
      ],
      cursor: _next(json),
    );
  }

  @override
  Future<bool> isPhotographerSaved(String uid, String photographerId) async {
    if (!canName(photographerId)) return false;
    final json = await _api.get(ApiPaths.savedPhotographer(photographerId));
    return json is Map && json['saved'] == true;
  }

  @override
  Future<void> setPhotographerSaved(
    String uid,
    String photographerId,
    bool saved,
  ) async {
    if (saved) {
      await _api.put(ApiPaths.savedPhotographer(photographerId), const {});
    } else {
      await _api.delete(ApiPaths.savedPhotographer(photographerId));
    }
  }

  @override
  Future<Set<String>> followingIds(String uid, {int limit = 100}) async {
    final json = await _api.get(ApiPaths.followingIds);
    final ids = json is Map && json['ids'] is List
        ? json['ids'] as List
        : const [];
    return {
      for (final id in ids.take(limit))
        if (id is String) id,
    };
  }

  @override
  Future<SocialCounts> counts(String uid) async {
    final json = await _api.get(ApiPaths.socialCounts);
    int n(String k) => json is Map && json[k] is int ? json[k] as int : 0;
    return SocialCounts(
      following: n('following'),
      savedPosts: n('savedPosts'),
      savedPhotographers: n('savedPhotographers'),
    );
  }

  @override
  Future<int?> followerCount(String photographerId) async {
    if (!canName(photographerId)) return null;
    try {
      final json = await _api.get(ApiPaths.photographer(photographerId));
      return json is Map && json['followerCount'] is int
          ? json['followerCount'] as int
          : null;
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Future<MarkerPage<SavedSpot>> savedSpots(
    String uid, {
    String? cursor,
    int limit = 20,
  }) async => savedSpotPageFromJson(
    await _api.get(ApiPaths.savedSpots, query: _page(cursor, limit)),
  );

  @override
  Stream<MarkerPage<SavedSpot>> watchSavedSpots(
    String uid, {
    int limit = 20,
  }) => watchQuery(
    topics: [savedTopic(uid)],
    channel: channel,
    fetch: () => savedSpots(uid, limit: limit),
  );

  /// `checkSavedSpots` for one spot.
  @override
  Future<bool> isSpotSaved(String uid, String spotId) async {
    if (!canName(spotId)) return false;
    final json = await _api.get(
      ApiPaths.savedSpotsCheck,
      query: {'spotIds': spotId},
    );
    return json is Map &&
        json['saved'] is List &&
        (json['saved'] as List).contains(spotId);
  }

  @override
  Future<void> setSpotSaved(String uid, String spotId, bool saved) async {
    if (saved) {
      await _api.put(ApiPaths.spotSave(spotId), const {});
    } else {
      await _api.delete(ApiPaths.spotSave(spotId));
    }
  }
}
