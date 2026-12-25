import 'package:flutter/foundation.dart';

/// A portfolio album of one photographer. [coverUrl] is filled by the
/// repository (explicit cover, else the first image of the first post): album
/// documents do not copy URLs.
@immutable
class AlbumSummary {
  const AlbumSummary({
    required this.id,
    required this.photographerId,
    required this.title,
    this.description = '',
    required this.position,
    required this.postCount,
    required this.mediaCount,
    required this.visible,
    this.coverPostId,
    this.coverImageIndex,
    this.coverUrl,
  });

  final String id;
  final String photographerId;
  final String title;
  final String description;
  final int position;
  final int postCount;
  final int mediaCount;
  final bool visible;
  final String? coverPostId;
  final int? coverImageIndex;
  final String? coverUrl;

  AlbumSummary withCoverUrl(String? url) => AlbumSummary(
    id: id,
    photographerId: photographerId,
    title: title,
    description: description,
    position: position,
    postCount: postCount,
    mediaCount: mediaCount,
    visible: visible,
    coverPostId: coverPostId,
    coverImageIndex: coverImageIndex,
    coverUrl: url,
  );

  @override
  bool operator ==(Object other) =>
      other is AlbumSummary &&
      other.id == id &&
      other.photographerId == photographerId &&
      other.title == title &&
      other.description == description &&
      other.position == position &&
      other.postCount == postCount &&
      other.mediaCount == mediaCount &&
      other.visible == visible &&
      other.coverPostId == coverPostId &&
      other.coverImageIndex == coverImageIndex &&
      other.coverUrl == coverUrl;

  @override
  int get hashCode => Object.hash(
    id,
    photographerId,
    title,
    description,
    position,
    postCount,
    mediaCount,
    visible,
    coverPostId,
    coverImageIndex,
    coverUrl,
  );
}

/// What to do with an album's cover: let the first post decide, or pick one
/// image of a post in the album.
sealed class AlbumCoverChoice {
  const AlbumCoverChoice();
}

class AlbumCoverAuto extends AlbumCoverChoice {
  const AlbumCoverAuto();
}

class AlbumCoverPick extends AlbumCoverChoice {
  const AlbumCoverPick(this.postId, this.imageIndex);
  final String postId;
  final int imageIndex;
}

/// Carries the server's error code (`conflict`, `limit_exceeded`,
/// `invalid_argument`, `permission_denied`, `not_found`, ...).
class AlbumError implements Exception {
  const AlbumError(this.code, {this.field});
  final String code;

  /// The input the server refused (`details.field`: `title`, `description`);
  /// never user text.
  final String? field;

  @override
  String toString() => 'AlbumError($code${field == null ? '' : ', $field'})';
}
