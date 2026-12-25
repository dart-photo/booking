// lib/data/content/wire_post.dart
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/http/api_client.dart';

/// JSON ⇄ the content models of the booking-be contract (#52): `PostSummary`,
/// `PostPage`, `CreatePostRequest`.

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

String _str(Object? v) => v is String ? v : _malformed();
String? _optStr(Object? v) => v is String ? v : null;
int _int(Object? v, [int fallback = 0]) => v is int ? v : fallback;

PostImage _image(Object? json) {
  final m = _map(json);
  return PostImage(
    url: _str(m['url']),
    width: m['width'] is int ? m['width'] as int : null,
    height: m['height'] is int ? m['height'] as int : null,
  );
}

/// A `PostSummary` of the wire. A post whose images could not all be read has
/// none left out silently: the server drops unreadable images, and a post with
/// no image at all is malformed (the model requires one).
PostSummary postFromJson(Object? json) {
  final m = _map(json);
  final images = (m['images'] is List ? m['images'] as List : _malformed())
      .map(_image)
      .toList();
  if (images.isEmpty) _malformed();
  final created = DateTime.tryParse(_str(m['createdAt']));
  if (created == null) _malformed();
  return PostSummary(
    id: _str(m['id']),
    kind: PostKind.fromCode(_optStr(m['kind'])),
    authorId: _str(m['authorId']),
    photographerId: _optStr(m['photographerId']) ?? '',
    serviceId: _optStr(m['serviceId']) ?? '',
    bookingId: _optStr(m['bookingId']),
    images: images,
    caption: _optStr(m['caption']) ?? '',
    locationName: _optStr(m['locationName']),
    styleId: _optStr(m['styleId']),
    specialtyId: _optStr(m['specialtyId']),
    hashtags: [
      for (final t
          in (m['hashtags'] is List ? m['hashtags'] as List : const []))
        if (t is String) t,
    ],
    inPortfolio: m['inPortfolio'] == true,
    albumId: _optStr(m['albumId']),
    albumPosition: m['albumPosition'] is int ? m['albumPosition'] as int : null,
    likeCount: _int(m['likeCount']),
    saveCount: _int(m['saveCount']),
    eventId: _optStr(m['eventId']),
    createdAt: created.toUtc(),
  );
}

/// `{items, next}` → a page; `next` becomes the cursor for the following page.
/// A post that cannot be read (for instance every image unreadable, so the
/// server sent none) is left out, as the Firestore adapter skips a bad
/// document, instead of failing the whole page.
PostPage postPageFromJson(Object? json) {
  final m = _map(json);
  final items = m['items'] is List ? m['items'] as List : _malformed();
  return PostPage(
    posts: [for (final i in items) ?tryPostFromJson(i)],
    nextCursor: _optStr(m['next']),
  );
}

/// [postFromJson], or null when the item is malformed.
PostSummary? tryPostFromJson(Object? json) {
  try {
    return postFromJson(json);
  } on ApiException {
    return null;
  } on TypeError {
    return null;
  }
}

/// `CreatePostRequest` for [d]. Every image must carry the file id the API
/// gave it on upload (`HttpMediaUploader`); a URL alone cannot be posted.
Map<String, Object?> createPostBody(PostDraft d) {
  final fileIds = <String>[];
  for (final i in d.images) {
    final id = i.fileId;
    if (id == null || id.isEmpty) {
      throw StateError(
        'post ${d.id}: an image has no file id; upload it through the API first',
      );
    }
    fileIds.add(id);
  }
  return {
    'id': d.id,
    'serviceId': d.serviceId,
    'imageFileIds': fileIds,
    'caption': d.caption,
    if (d.specialtyId != null) 'specialtyId': d.specialtyId,
    if (d.styleId != null) 'styleId': d.styleId,
    if (d.locationName != null) 'locationName': d.locationName,
    'inPortfolio': d.inPortfolio,
    if (d.albumId != null) 'albumId': d.albumId,
    if (d.spotId != null) 'spotId': d.spotId,
  };
}
