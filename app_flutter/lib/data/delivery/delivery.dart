import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:photobooking/data/http/wire.dart';

part 'delivery.freezed.dart';

@Freezed(fromJson: false, toJson: false)
abstract class DeliverySampleRef with _$DeliverySampleRef {
  const factory DeliverySampleRef({
    required String fileId,
    required String path,
    required String thumbPath,
    required int width,
    required int height,
  }) = _DeliverySampleRef;

  factory DeliverySampleRef.fromJson(Map<String, dynamic> json) =>
      deliverySampleFromJson(json);
}

@Freezed(fromJson: false, toJson: false)
abstract class DeliveryDecision with _$DeliveryDecision {
  const factory DeliveryDecision({
    required String kind, // 'approve' | 'request_revision'
    String? note,
    @Default(<DeliveryPhotoNote>[]) List<DeliveryPhotoNote> photoNotes,
    required DateTime at,
    @Default(false) bool auto,
    @Default(false) bool extra,
  }) = _DeliveryDecision;

  factory DeliveryDecision.fromJson(Map<String, dynamic> json) =>
      deliveryDecisionFromJson(json);
}

@Freezed(fromJson: false, toJson: false)
abstract class DeliveryPhotoNote with _$DeliveryPhotoNote {
  const factory DeliveryPhotoNote({
    required int sampleIndex,
    required String note,
  }) = _DeliveryPhotoNote;

  factory DeliveryPhotoNote.fromJson(Map<String, dynamic> json) =>
      deliveryPhotoNoteFromJson(json);
}

@Freezed(fromJson: false, toJson: false)
abstract class DeliveryRound with _$DeliveryRound {
  const factory DeliveryRound({
    required String bookingId,
    required int round,
    required List<DeliverySampleRef> samples,
    required int photoCount,
    required String linkHost,
    String? note,
    required DateTime submittedAt,
    required String submittedBy,
    DeliveryDecision? decision,
  }) = _DeliveryRound;

  factory DeliveryRound.fromJson(Map<String, dynamic> json) =>
      deliveryRoundFromJson(json);
}

@Freezed(fromJson: false, toJson: false)
abstract class DeliveryLink with _$DeliveryLink {
  const factory DeliveryLink({
    required String link,
    required int round,
    DateTime? unlockedAt,
  }) = _DeliveryLink;

  factory DeliveryLink.fromJson(Map<String, dynamic> json) =>
      deliveryLinkFromJson(json);
}

enum SampleStatus { processing, ready, failed }

@Freezed(fromJson: false, toJson: false)
abstract class StagedSample with _$StagedSample {
  const factory StagedSample({
    required String fileId,
    required SampleStatus status,
    String? path,

    /// Storage path in Firestore mode, the server-resolved url in API mode.
    String? thumbPath,
    String? failure,
  }) = _StagedSample;

  factory StagedSample.fromJson(Map<String, dynamic> json) =>
      stagedSampleFromJson(json);
}
