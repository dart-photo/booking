// lib/data/review/http_review_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/delivery/delivery_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/review/review_repository.dart';

/// `ReviewRepository` over the booking-be API (#55). A booking's review is
/// live on `booking:<id>:review` (an event says "fetch again"). Failures leave
/// as [ReviewException] with the code the Firestore adapter gave the same case.
class HttpReviewRepository implements ReviewRepository {
  HttpReviewRepository({required this.api, this.channel});

  final ApiClient api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw ReviewException(reviewErrorCodeOf(e.code), e.toString(), e.field);
    }
  }

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  /// The photographer's review of the booking. The screens ask for the studio
  /// review of a studio booking by its Firestore doc id
  /// (`studioReviewDocId`, `<bookingId>_studio`): the API answers both rows on
  /// the base booking, so that id reads the base booking's `studioReview`.
  @override
  Stream<Review?> watchReview(String bookingId) {
    final studio = bookingId.endsWith(_studioSuffix);
    final baseId = studio
        ? bookingId.substring(0, bookingId.length - _studioSuffix.length)
        : bookingId;
    return watchQuery(
      topics: [DeliveryTopics.review(baseId)],
      channel: channel,
      fetch: () => _guard(() async {
        final res = _object(await api.get(ApiPaths.bookingReview(baseId)));
        final review = res[studio ? 'studioReview' : 'review'];
        return review == null ? null : reviewFromJson(review);
      }),
    );
  }

  static const _studioSuffix = '_studio';

  @override
  Future<ReviewPage> forPhotographer(
    String photographerId, {
    String? after,
    int limit = 10,
  }) => _guard(() async {
    final res = await api.get(
      ApiPaths.photographerReviews(photographerId),
      query: {'after': ?after, 'limit': '$limit'},
    );
    return reviewPageFromJson(res);
  });

  /// `postId` (a client-chosen post id of the Firestore callable) has no
  /// place on the API: the server makes the real-shoot post itself.
  @override
  Future<String?> submit({
    required String bookingId,
    required Verdict verdict,
    required int hits,
    required List<ReviewReason> reasons,
    required String text,
    String? postId,
    List<ReviewPhoto> photos = const [],
    StudioReviewDraft? studio,
  }) => _guard(() async {
    final res = _object(
      await api.post(
        ApiPaths.bookingReview(bookingId),
        submitReviewBody(
          verdict: verdict,
          hits: hits,
          reasons: reasons,
          text: text,
          photos: photos,
          studio: studio,
        ),
        idempotencyKey: newUlid(),
      ),
    );
    final id = res['postId'];
    return id is String ? id : null;
  });
}

ReviewErrorCode reviewErrorCodeOf(String code) => switch (code) {
  'conflict' => ReviewErrorCode.conflict,
  'not_eligible' => ReviewErrorCode.notEligible,
  'permission_denied' || 'unauthenticated' => ReviewErrorCode.permissionDenied,
  'not_found' => ReviewErrorCode.notFound,
  'invalid_argument' => ReviewErrorCode.invalidArgument,
  'contact_leak' => ReviewErrorCode.contactLeak,
  ApiException.network => ReviewErrorCode.network,
  _ => ReviewErrorCode.unknown,
};
