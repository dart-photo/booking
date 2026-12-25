import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/media_uploader.dart';

/// Disputes of the signed-in user (S18). Reads are direct (parties only, by
/// rule); opening goes through the `openDispute` callable, which throws
/// [DisputeError] with the server code.
abstract class DisputeRepository {
  /// The opaque reference of an evidence photo, handed back to
  /// [uploadEvidence], [deleteEvidence], [evidenceUrl] and sent in
  /// `DisputeDraft.evidencePaths`. [fileId] must be fresh for every upload (a
  /// new ULID). Firestore mode: `disputeEvidence/{uid}/{disputeId}/{fileId}.jpg`
  /// (Storage refuses overwrites); the API names evidence by file id.
  String evidenceRef(String disputeId, String fileId);

  /// Uploads one evidence photo as an `ImagePurpose.document` JPEG.
  Stream<UploadEvent> uploadEvidence(PickedImage image, String ref);

  /// Removes an uploaded photo (allowed only before the dispute exists). A
  /// missing object is fine.
  Future<void> deleteEvidence(String ref);

  /// Opens the dispute; resolves to its id.
  Future<String> open(DisputeDraft draft);

  /// The dispute, live; null when it does not exist or is not readable.
  Stream<Dispute?> watch(String disputeId);

  /// My disputes (either party), newest first, one `get`.
  Future<List<Dispute>> mine({int limit = 10});

  /// A download URL for an evidence reference (an entry of
  /// `Dispute.evidencePaths`).
  Future<String> evidenceUrl(String ref);
}
