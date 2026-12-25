// lib/data/events/http_event_timeline_repository.dart
import 'dart:async';

import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/events/event_http_support.dart';
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/events/event_timeline.dart';
import 'package:photobooking/data/events/event_timeline_repository.dart';
import 'package:photobooking/data/events/event_topics.dart';
import 'package:photobooking/data/events/event_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

/// `EventTimelineRepository` over the booking-be API (#56). The pending
/// count is told on `event:{id}:timeline_pending` (managers only); a share
/// uploads `share` files and posts their ids.
class HttpEventTimelineRepository implements EventTimelineRepository {
  HttpEventTimelineRepository({
    required this.api,
    required this.uploader,
    this.uid,
    this.channel,
  });

  final ApiClient api;
  final MediaUploader uploader;
  final String? uid;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  @override
  Future<TimelinePage> page(
    String eventId, {
    TimelineStatus status = TimelineStatus.visible,
    String? cursor,
    int limit = 20,
  }) => guardEvent(() async {
    final json = await api.get(
      ApiPaths.eventTimeline(eventId),
      query: {'status': status.code, 'after': ?cursor, 'limit': '$limit'},
    );
    return timelinePageFromJson(json);
  });

  @override
  Stream<int> watchPendingCount(String eventId) => watchQuery(
    topics: [EventTopics.timelinePending(eventId)],
    channel: channel,
    fetch: () => guardEvent(() async {
      try {
        final n = asObject(
          await api.get(ApiPaths.eventTimelinePendingCount(eventId)),
        )['count'];
        return n is num ? n.toInt() : 0;
      } on ApiException catch (e) {
        // Only managers may read it; for anyone else there is nothing waiting.
        if (e.code == 'permission_denied' || e.code == 'not_found') return 0;
        rethrow;
      }
    }),
  );

  @override
  Future<String> share(
    String eventId, {
    required List<PickedImage> images,
    required String caption,
  }) => guardEvent(() async {
    final me = uid;
    if (me == null) throw const EventError('permission_denied');
    final postId = newUlid();
    final uploaded = <UploadedMedia>[];
    try {
      final files = <Map<String, Object?>>[];
      for (final image in images) {
        final media = await uploader
            .upload(
              image,
              storagePath: 'posts/$me/$postId/${newUlid()}.jpg',
              purpose: ImagePurpose.share,
            )
            .lastWhere((e) => e.isDone)
            .then((e) => e.media!);
        uploaded.add(media);
        final fileId = media.fileId;
        if (fileId == null) throw const EventError('unknown');
        files.add({'fileId': fileId, 'w': ?media.width, 'h': ?media.height});
      }
      await api.post(ApiPaths.eventTimelinePosts(eventId), {
        'postId': postId,
        'images': files,
        'caption': caption,
      });
      return postId;
    } catch (e) {
      // A lost answer may still mean the post landed: its files stay then
      // (an orphan is cheaper than a post with broken photos).
      final code = switch (e) {
        EventError(:final code) => code,
        ApiException(:final code) => code,
        _ => 'unknown',
      };
      final ambiguous =
          code == ApiException.network ||
          code == ApiException.malformed ||
          code == 'unknown' ||
          code == 'internal';
      if (!ambiguous || uploaded.length < images.length) {
        for (final m in uploaded) {
          final id = m.fileId;
          if (id == null) continue;
          try {
            await api.delete(ApiPaths.file(id));
          } catch (_) {
            // Nothing else depends on a file we could not delete.
          }
        }
      }
      rethrow;
    }
  });

  @override
  Future<void> moderate(
    String eventId,
    String postId,
    TimelineAction action,
  ) => guardEvent(() async {
    await api.post(ApiPaths.eventTimelineModeration(eventId), {
      'postId': postId,
      'action': action.code,
    });
  });
}
