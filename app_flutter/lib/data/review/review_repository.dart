import 'package:photobooking/data/review/review.dart';

enum ReviewErrorCode {
  conflict,
  notEligible,
  permissionDenied,
  notFound,
  invalidArgument,

  /// The text carries a phone number, e-mail, link, Zalo or social handle
  /// (wire `contact_leak`, be#18); nothing was written. [ReviewException.field]
  /// is `text` or `studio.text`.
  contactLeak,
  network,
  unknown,
}

class ReviewException implements Exception {
  const ReviewException(this.code, [this.message, this.field]);
  final ReviewErrorCode code;
  final String? message;

  /// The field the server blamed (`details.field`), if any.
  final String? field;

  @override
  String toString() => 'ReviewException($code, $message)';
}

abstract class ReviewRepository {
  Stream<Review?> watchReview(String bookingId);

  Future<ReviewPage> forPhotographer(
    String photographerId, {
    /// The `next` of the previous page (opaque).
    String? after,
    int limit = 10,
  });

  Future<String?> submit({
    required String bookingId,
    required Verdict verdict,
    required int hits,
    required List<ReviewReason> reasons,
    required String text,
    String? postId,
    List<ReviewPhoto> photos = const [],

    /// The studio block; required for a studio booking, absent otherwise
    /// (#136 Decision 21: both documents are written in one call).
    StudioReviewDraft? studio,
  });
}
