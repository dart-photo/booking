// lib/data/content/http_post_repository.dart
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// At most this many ids per `?ids=` request (the server's limit).
const kIdsPerRequest = 50;

/// True for an id that can name a post (and a path segment) on the API.
bool canName(String id) => id.isNotEmpty && !id.contains('/');

/// `PostRepository` over the booking-be API (#52). Paging uses the server's
/// opaque `next` cursor; a cursor the server rejects gives an empty last page.
class HttpPostRepository implements PostRepository {
  HttpPostRepository(this._api);
  final ApiClient _api;

  Future<PostPage> _page(
    String path,
    Map<String, String> query,
    String? cursor,
    int limit,
  ) async {
    try {
      final json = await _api.get(
        path,
        query: {...query, 'after': ?cursor, 'limit': '${clampPageSize(limit)}'},
      );
      return postPageFromJson(json);
    } on ApiException catch (e) {
      // A stale or foreign cursor, or a list of something that no longer exists.
      if ((e.code == 'invalid_argument' && cursor != null) ||
          e.code == 'not_found') {
        return const PostPage();
      }
      rethrow;
    }
  }

  @override
  Future<PostPage> feed({
    PostKind? kind,
    String? specialtyId,
    String? cursor,
    int limit = 20,
  }) => _page(
    ApiPaths.posts,
    {if (kind != null) 'kind': kind.code, 'specialtyId': ?specialtyId},
    cursor,
    limit,
  );

  @override
  Future<PostPage> byPhotographer(
    String photographerId, {
    String? cursor,
    int limit = 20,
  }) async {
    if (!canName(photographerId)) return const PostPage();
    return _page(
      ApiPaths.photographerPosts(photographerId),
      const {},
      cursor,
      limit,
    );
  }

  @override
  Future<PostPage> byAuthor(
    String uid, {
    PostKind? kind,
    String? cursor,
    int limit = 20,
  }) async {
    if (!canName(uid)) return const PostPage();
    return _page(
      ApiPaths.userPosts(uid),
      {if (kind != null) 'kind': kind.code},
      cursor,
      limit,
    );
  }

  @override
  Future<int> countByAuthor(String uid, {PostKind? kind}) async {
    if (!canName(uid)) return 0;
    final json = await _api.get(
      ApiPaths.userPostsCount(uid),
      query: {if (kind != null) 'kind': kind.code},
    );
    final count = json is Map && json['count'] is int
        ? json['count'] as int
        : null;
    if (count == null) throw const ApiException(200, ApiException.malformed);
    return count;
  }

  @override
  Future<PostPage> byAlbum(
    String albumId, {
    String? cursor,
    int limit = 24,
  }) async {
    if (!canName(albumId)) return const PostPage();
    return _page(ApiPaths.albumPosts(albumId), const {}, cursor, limit);
  }

  @override
  Future<PostSummary?> byId(String postId) async {
    if (!canName(postId)) return null;
    try {
      return postFromJson(await _api.get(ApiPaths.post(postId)));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Future<Map<String, PostSummary>> byIds(Iterable<String> ids) async {
    final wanted = ids.where(canName).toSet().toList();
    final out = <String, PostSummary>{};
    for (var i = 0; i < wanted.length; i += kIdsPerRequest) {
      final chunk = wanted.sublist(
        i,
        i + kIdsPerRequest > wanted.length ? wanted.length : i + kIdsPerRequest,
      );
      final page = postPageFromJson(
        await _api.get(ApiPaths.posts, query: {'ids': chunk.join(',')}),
      );
      for (final p in page.posts) {
        out[p.id] = p;
      }
    }
    return out;
  }
}
