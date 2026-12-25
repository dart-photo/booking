// lib/data/delivery/http_delivery_repository.dart
import 'dart:async';

import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/delivery/delivery.dart';
import 'package:photobooking/data/delivery/delivery_repository.dart';
import 'package:photobooking/data/delivery/delivery_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

/// `DeliveryRepository` over the booking-be API (#55). Reads are live through
/// `booking:<id>:delivery` (rounds, link) and `booking:<id>:delivery_samples`
/// (the provider's staged samples); an event only says "fetch again". A
/// refusal leaves as a [DeliveryException] carrying the server's error code
/// (`conflict`, `permission_denied`, ...), which [deliveryErrorOf] maps.
///
/// Sample images: the API answers a resolved url per sample, which the models
/// keep in `path` / `thumbPath`, so [imageUrl] returns its argument.
///
/// The screens name a new sample with a local id (a fresh ULID) before the
/// upload; over the API the file id is the server's. This adapter remembers
/// which local id stands for which server file and shows, submits and
/// discards by the local id while it knows it. Samples it does not know (an
/// earlier session) keep their server id.
class HttpDeliveryRepository implements DeliveryRepository {
  HttpDeliveryRepository({
    required this.api,
    required this.uploader,
    this.channel,
  });

  final ApiClient api;
  final MediaUploader uploader;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  /// Local sample id -> server file id, and back.
  final Map<String, String> _serverOf = {};
  final Map<String, String> _localOf = {};

  String _server(String id) => _serverOf[id] ?? id;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw DeliveryException(e.code);
    }
  }

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  @override
  Stream<List<DeliveryRound>> watchRounds(String bookingId) => watchQuery(
    topics: [DeliveryTopics.delivery(bookingId)],
    channel: channel,
    fetch: () => _guard(() async {
      final res = _object(await api.get(ApiPaths.deliveryRounds(bookingId)));
      return listReported(
        res['items'],
        deliveryRoundFromJson,
        list: 'delivery rounds',
      );
    }),
  );

  @override
  Stream<DeliveryLink?> watchLink(String bookingId) => watchQuery(
    topics: [DeliveryTopics.delivery(bookingId)],
    channel: channel,
    fetch: () => _guard(() async {
      try {
        final res = _object(await api.get(ApiPaths.deliveryLink(bookingId)));
        final link = res['link'];
        return link == null ? null : deliveryLinkFromJson(link);
      } on ApiException catch (e) {
        // Locked or not for this caller: no link, like the Firestore reader.
        if (e.code == 'permission_denied') return null;
        rethrow;
      }
    }),
  );

  @override
  Stream<List<StagedSample>> watchStagedSamples(String bookingId) => watchQuery(
    topics: [DeliveryTopics.deliverySamples(bookingId)],
    channel: channel,
    fetch: () => _guard(() async {
      final res = _object(await api.get(ApiPaths.deliverySamples(bookingId)));
      return [
        for (final s in listReported(
          res['items'],
          stagedSampleFromJson,
          list: 'delivery samples',
        ))
          _localOf[s.fileId] == null ? s : s.copyWith(fileId: _localOf[s.fileId]!),
      ];
    }),
  );

  /// Uploads through the shared uploader (`POST /v1/files`, the object store,
  /// `complete`, wait until the watermarked sample is ready), then stages the
  /// file for the booking with `PUT .../samples/{fileId}`. The done event is
  /// emitted once the sample is staged.
  @override
  Stream<UploadEvent> uploadSample({
    required String bookingId,
    required String uploaderId,
    required String fileId,
    required PickedImage image,
  }) async* {
    await for (final event in uploader.upload(
      image,
      storagePath: fileId,
      purpose: ImagePurpose.deliverySample,
    )) {
      final media = event.media;
      if (media == null) {
        yield event;
        continue;
      }
      final serverId = media.fileId ?? media.storagePath;
      // Known before the attach: its own realtime event can refetch the staged
      // samples before the PUT answers, and that read must find the tile.
      _serverOf[fileId] = serverId;
      _localOf[serverId] = fileId;
      try {
        await _guard(() async {
          await api.put(ApiPaths.deliverySample(bookingId, serverId), const {});
        });
      } catch (_) {
        _serverOf.remove(fileId);
        _localOf.remove(serverId);
        rethrow;
      }
      yield event;
    }
  }

  @override
  Future<void> discardSample({
    required String bookingId,
    required String uploaderId,
    required String fileId,
  }) => _guard(() async {
    try {
      await api.delete(ApiPaths.deliverySample(bookingId, _server(fileId)));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return;
      rethrow;
    }
  });

  @override
  Future<int> submit({
    required String bookingId,
    required List<String> sampleIds,
    required String link,
    required int photoCount,
    String? note,
  }) => _guard(() async {
    final res = _object(
      await api.post(
        ApiPaths.deliverySubmit(bookingId),
        submitDeliveryBody(
          sampleIds: [for (final id in sampleIds) _server(id)],
          link: link,
          photoCount: photoCount,
          note: note,
        ),
        idempotencyKey: newUlid(),
      ),
    );
    final round = res['round'];
    if (round is! int) throw const ApiException(200, ApiException.malformed);
    return round;
  });

  @override
  Future<void> approve(String bookingId) => _guard(() async {
    await api.post(ApiPaths.deliveryApprove(bookingId), const {});
  });

  @override
  Future<void> requestRevision({
    required String bookingId,
    String? note,
    List<DeliveryPhotoNote> photoNotes = const [],
    bool extra = false,
  }) => _guard(() async {
    await api.post(
      ApiPaths.deliveryRequestRevision(bookingId),
      requestRevisionBody(note: note, photoNotes: photoNotes, extra: extra),
    );
  });

  @override
  Future<void> answerExtraRound({
    required String bookingId,
    required bool grant,
  }) => _guard(() async {
    await api.post(ApiPaths.deliveryAnswerExtraRound(bookingId), {
      'grant': grant,
    });
  });

  @override
  Future<String> imageUrl(String ref) async => ref;
}
