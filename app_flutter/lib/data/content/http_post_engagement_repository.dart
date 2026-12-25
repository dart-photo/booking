// lib/data/content/http_post_engagement_repository.dart
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// `PostEngagementRepository` over the API (#52). The server knows the caller
/// from the token, so [uid] is not sent; markers are `PUT`/`DELETE`, idempotent.
class HttpPostEngagementRepository implements PostEngagementRepository {
  HttpPostEngagementRepository(this._api);
  final ApiClient _api;

  Future<({Set<String> liked, Set<String> saved})> _markers(
    List<String> ids,
  ) async {
    final liked = <String>{};
    final saved = <String>{};
    for (var i = 0; i < ids.length; i += kIdsPerRequest) {
      final chunk = ids.sublist(
        i,
        i + kIdsPerRequest > ids.length ? ids.length : i + kIdsPerRequest,
      );
      final json = await _api.get(
        ApiPaths.myEngagement,
        query: {'postIds': chunk.join(',')},
      );
      if (json is! Map) throw const ApiException(200, ApiException.malformed);
      liked.addAll([
        for (final x in (json['liked'] as List? ?? const []))
          if (x is String) x,
      ]);
      saved.addAll([
        for (final x in (json['saved'] as List? ?? const []))
          if (x is String) x,
      ]);
    }
    return (liked: liked, saved: saved);
  }

  @override
  Future<PostEngagement> engagementFor(String uid, String postId) async {
    if (!canName(postId)) return const PostEngagement();
    final m = await _markers([postId]);
    return PostEngagement(
      liked: m.liked.contains(postId),
      saved: m.saved.contains(postId),
    );
  }

  @override
  Future<Set<String>> savedAmong(String uid, Iterable<String> postIds) async {
    final ids = postIds.where(canName).toSet().toList();
    if (ids.isEmpty) return {};
    return (await _markers(ids)).saved;
  }

  Future<void> _mark(String path, bool on) async {
    if (on) {
      await _api.put(path, const {});
    } else {
      await _api.delete(path);
    }
  }

  @override
  Future<void> setLiked(String uid, String postId, bool liked) =>
      _mark(ApiPaths.postLike(postId), liked);

  @override
  Future<void> setSaved(String uid, String postId, bool saved) =>
      _mark(ApiPaths.postSave(postId), saved);

  @override
  Future<bool> isFollowing(String uid, String photographerId) async {
    if (!canName(photographerId)) return false;
    final json = await _api.get(ApiPaths.follow(photographerId));
    return json is Map && json['following'] == true;
  }

  @override
  Future<void> setFollowing(
    String uid,
    String photographerId,
    bool following,
  ) => _mark(ApiPaths.follow(photographerId), following);
}
