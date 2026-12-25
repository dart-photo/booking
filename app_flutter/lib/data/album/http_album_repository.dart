// lib/data/album/http_album_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/album/album.dart';
import 'package:photobooking/data/album/album_repository.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';

/// `AlbumRepository` over the booking-be API (#52). Lists are live through the
/// realtime topic `photographer:<id>:albums`; writes throw [AlbumError] with
/// the server's code.
class HttpAlbumRepository implements AlbumRepository {
  HttpAlbumRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw AlbumError(e.code, field: e.field);
    }
  }

  AlbumSummary _album(Object? json) {
    final m = json is Map<String, dynamic>
        ? json
        : throw const ApiException(200, ApiException.malformed);
    final cover = m['cover'] is Map
        ? (m['cover'] as Map).cast<String, dynamic>()
        : null;
    return AlbumSummary(
      id: m['id'] as String,
      photographerId: m['photographerId'] as String,
      title: m['title'] as String,
      description: m['description'] as String? ?? '',
      position: m['position'] as int,
      postCount: m['postCount'] as int,
      mediaCount: m['mediaCount'] as int,
      visible: m['visible'] == true,
      coverPostId: cover?['postId'] as String?,
      coverImageIndex: cover?['imageIndex'] as int?,
      coverUrl: cover?['url'] as String?,
    );
  }

  /// No explicit cover: the first image of the first post, as the Firestore adapter shows it.
  Future<AlbumSummary> _withCover(AlbumSummary a) async {
    if (a.coverUrl != null || a.postCount == 0) return a;
    try {
      final page = postPageFromJson(
        await _api.get(ApiPaths.albumPosts(a.id), query: {'limit': '1'}),
      );
      return page.posts.isEmpty
          ? a
          : a.withCoverUrl(page.posts.first.cover.url);
    } catch (_) {
      // As the Firestore adapter: a cover that cannot be read leaves the album without one.
      return a;
    }
  }

  @override
  Stream<List<AlbumSummary>> watchAlbums(
    String photographerId, {
    required bool includeEmpty,
  }) => watchQuery(
    topics: ['photographer:$photographerId:albums'],
    channel: channel,
    fetch: () async {
      final json = await _api.get(
        ApiPaths.photographerAlbums(photographerId),
        query: {'includeEmpty': '$includeEmpty'},
      );
      final items = json is Map && json['items'] is List
          ? json['items'] as List
          : const [];
      return Future.wait([for (final i in items) _withCover(_album(i))]);
    },
  );

  @override
  Future<AlbumSummary?> album(String albumId) async {
    try {
      return await _withCover(_album(await _api.get(ApiPaths.album(albumId))));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      throw AlbumError(e.code, field: e.field);
    }
  }

  @override
  Future<String> create({required String title, String description = ''}) =>
      _guard(() async {
        final json = await _api.post(ApiPaths.albums, {
          'title': title,
          if (description.isNotEmpty) 'description': description,
        }, idempotencyKey: newUlid());
        return _album(json).id;
      });

  @override
  Future<void> update(
    String albumId, {
    String? title,
    String? description,
    AlbumCoverChoice? cover,
  }) => _guard(
    () => _api.patch(ApiPaths.album(albumId), {
      'title': ?title,
      'description': ?description,
      if (cover != null)
        'cover': switch (cover) {
          AlbumCoverPick(:final postId, :final imageIndex) => {
            'postId': postId,
            'imageIndex': imageIndex,
          },
          AlbumCoverAuto() => null,
        },
    }),
  );

  @override
  Future<void> delete(String albumId) =>
      _guard(() => _api.delete(ApiPaths.album(albumId)));

  @override
  Future<void> reorder(List<String> albumIds) =>
      _guard(() => _api.post(ApiPaths.albumsReorder, {'albumIds': albumIds}));

  @override
  Future<void> movePosts(String? albumId, List<String> postIds) => _guard(
    () => _api.post(ApiPaths.albumsMovePosts, {
      'albumId': albumId,
      'postIds': postIds,
    }),
  );

  @override
  Future<void> reorderPosts(String albumId, List<String> postIds) => _guard(
    () => _api.post(ApiPaths.albumReorderPosts(albumId), {'postIds': postIds}),
  );
}
