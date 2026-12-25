// lib/data/disputes/http_dispute_repository.dart
import 'dart:async';

import 'package:photobooking/data/delivery/delivery_topics.dart';
import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/disputes/dispute_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

/// `DisputeRepository` over the booking-be API (#55). A dispute is live on
/// `dispute:<id>`. Evidence is named by file id: the ref the uploader hands
/// back (`UploadedMedia.storagePath`, the server file id) is what
/// `DisputeDraft.evidencePaths` carries and what [open] sends as
/// `evidenceFileIds`. A refusal leaves as [DisputeError] with the server code.
class HttpDisputeRepository implements DisputeRepository {
  HttpDisputeRepository({
    required this.api,
    required this.uid,
    required this.uploader,
    this.channel,
  });

  final ApiClient api;

  /// The signed-in user; null when signed out.
  final String? uid;
  final MediaUploader uploader;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  /// The newest server-resolved url per evidence file id, from the disputes
  /// read so far (a party reads the url of the other party's evidence only
  /// through the dispute, not through `GET /v1/files`).
  final Map<String, String> _urls = {};

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw DisputeError(e.code);
    }
  }

  Dispute _remember(Dispute d) {
    d.evidenceUrls.forEach((id, url) {
      if (url != null) _urls[id] = url;
    });
    return d;
  }

  /// The API names evidence by the file id the server gives at upload, so this
  /// ref is only a placeholder for the upload: the real one comes back in the
  /// done event.
  @override
  String evidenceRef(String disputeId, String fileId) => fileId;

  @override
  Stream<UploadEvent> uploadEvidence(PickedImage image, String ref) =>
      uploader.upload(image, storagePath: ref, purpose: ImagePurpose.document);

  @override
  Future<void> deleteEvidence(String ref) => _guard(() => uploader.delete(ref));

  @override
  Future<String> open(DisputeDraft draft) => _guard(() async {
    final res = await api.post(ApiPaths.disputes, openDisputeBody(draft));
    return _remember(disputeFromJson(res)).id;
  });

  Future<Dispute?> _get(String id) => _guard(() async {
    try {
      return _remember(disputeFromJson(await api.get(ApiPaths.dispute(id))));
    } on ApiException catch (e) {
      // Not mine and unknown answer alike.
      if (e.code == 'permission_denied' || e.code == 'not_found') return null;
      rethrow;
    }
  });

  @override
  Stream<Dispute?> watch(String disputeId) {
    if (disputeId.isEmpty || disputeId.contains('/')) {
      return Stream.value(null);
    }
    return watchQuery(
      topics: [DeliveryTopics.dispute(disputeId)],
      channel: channel,
      fetch: () => _get(disputeId),
    );
  }

  @override
  Future<List<Dispute>> mine({int limit = 10}) async {
    if (uid == null) return const [];
    return _guard(() async {
      final res = await api.get(ApiPaths.disputes, query: {'limit': '$limit'});
      if (res is! Map<String, dynamic>) {
        throw const ApiException(200, ApiException.malformed);
      }
      return [
        for (final d in listReported(
          res['items'],
          disputeFromJson,
          list: 'disputes',
        ))
          _remember(d),
      ];
    });
  }

  @override
  Future<String> evidenceUrl(String ref) => _guard(() async {
    final known = _urls[ref];
    if (known != null) return known;
    // An evidence file of the caller's own that no dispute listed yet.
    final res = await api.get(ApiPaths.file(ref));
    final url = res is Map ? res['url'] : null;
    if (url is! String) throw const ApiException(404, 'not_found');
    return _urls[ref] = url;
  });
}
