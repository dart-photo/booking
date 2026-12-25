import 'package:flutter/foundation.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/wire.dart';

export 'package:photobooking/core/format.dart' show kTomatoPctMinReviews;

/// The two sides of a review: tomato = satisfied, brick = not satisfied.
enum Verdict {
  tomato,
  brick;

  String get code => name;

  static Verdict? fromCode(Object? c) {
    for (final v in values) {
      if (v.code == c) return v;
    }
    return null;
  }
}

/// Why a brick was thrown (a tomato carries none).
enum ReviewReason {
  late('late'),
  notAsPortfolio('not_as_portfolio'),
  slowDelivery('slow_delivery'),
  attitude('attitude'),
  priceChanged('price_changed'),
  other('other');

  const ReviewReason(this.code);
  final String code;

  static ReviewReason? fromCode(Object? c) {
    for (final r in values) {
      if (r.code == c) return r;
    }
    return null;
  }
}

/// Why a brick was thrown at the studio of a studio booking (#136
/// Decision 21); labels from the mock.
enum StudioReviewReason {
  lateAssignment('late_assignment'),
  slowResponse('slow_response'),
  priceChanged('price_changed'),
  poorAssignment('poor_assignment'),
  other('other');

  const StudioReviewReason(this.code);
  final String code;

  static StudioReviewReason? fromCode(Object? c) {
    for (final r in values) {
      if (r.code == c) return r;
    }
    return null;
  }
}

/// The studio block of a studio booking's review: sent with the member
/// block in one `submitReview` call (#130 field names).
@immutable
class StudioReviewDraft {
  const StudioReviewDraft({
    required this.verdict,
    required this.hits,
    this.reasons = const [],
    required this.text,
  });

  final Verdict verdict;
  final int hits;

  /// Only on a brick.
  final List<StudioReviewReason> reasons;
  final String text;

  Map<String, dynamic> toMap() => {
    'verdict': verdict.code,
    'hits': hits,
    'reasons': [for (final r in reasons) r.code],
    'text': text,
  };

  @override
  bool operator ==(Object other) =>
      other is StudioReviewDraft &&
      other.verdict == verdict &&
      other.hits == hits &&
      listEquals(other.reasons, reasons) &&
      other.text == text;

  @override
  int get hashCode => Object.hash(verdict, hits, Object.hashAll(reasons), text);
}

/// The document of a studio booking's studio review (Decision 21): the
/// member review keeps `reviews/{bookingId}`.
String studioReviewDocId(String bookingId) => '${bookingId}_studio';

/// Most taps on one side of the pad.
const int kReviewHitsMax = kVerdictHitsMax;

/// Display mirror of the server rule `round2(0.4 + 0.6 * log10(hits))`; the
/// server computes the stored value.
double intensityOf(int hits) => verdictIntensity(hits);

@immutable
class Review {
  Review({
    required this.bookingId,
    this.subjectType = 'photographer',
    String? subjectId,
    required this.customerId,
    required this.photographerId,
    required this.serviceId,
    this.serviceName,
    this.bookingDay,
    required this.verdict,
    this.hits = 1,
    double? intensity,
    this.reasons = const [],
    this.studioReasons = const [],
    required this.text,
    this.photoPostId,
    required this.createdAt,
    this.viaStudioId,
    this.viaStudioName,
    this.assigneeId,
    this.assigneeName,
  })  : subjectId = subjectId ?? photographerId,
        intensity = intensity ?? intensityOf(hits);

  /// The booking this review is about (not always the document id: a studio
  /// review lives in `{bookingId}_studio`).
  final String bookingId;

  /// `photographer` or `studio`: whose stats this review counts into.
  final String subjectType;
  final String subjectId;
  final String customerId;
  final String photographerId;
  final String serviceId;

  /// Snapshots taken from the booking, for the reviews tab.
  final String? serviceName;

  /// `yyyy-MM-dd`.
  final String? bookingDay;
  final Verdict verdict;
  final int hits;
  final double intensity;
  final List<ReviewReason> reasons;

  /// A studio review's brick reasons ([reasons] stays empty on one).
  final List<StudioReviewReason> studioReasons;
  final String text;
  final String? photoPostId;
  final DateTime createdAt;

  /// Member review of a studio booking: the studio it was booked through.
  /// The name is a snapshot; null when absent or '' (no name).
  final String? viaStudioId;
  final String? viaStudioName;

  /// Studio review of a studio booking: who shot it (snapshot name, null
  /// when absent or '').
  final String? assigneeId;
  final String? assigneeName;

  bool get isStudioReview => subjectType == 'studio';

  /// The wire form (`ReviewView`); a missing required field or an unknown
  /// verdict is `ApiException.malformed`.
  factory Review.fromJson(Map<String, dynamic> json) => reviewFromJson(json);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Review &&
          bookingId == other.bookingId &&
          subjectType == other.subjectType &&
          subjectId == other.subjectId &&
          customerId == other.customerId &&
          photographerId == other.photographerId &&
          serviceId == other.serviceId &&
          serviceName == other.serviceName &&
          bookingDay == other.bookingDay &&
          verdict == other.verdict &&
          hits == other.hits &&
          intensity == other.intensity &&
          listEquals(reasons, other.reasons) &&
          listEquals(studioReasons, other.studioReasons) &&
          text == other.text &&
          photoPostId == other.photoPostId &&
          createdAt == other.createdAt &&
          viaStudioId == other.viaStudioId &&
          viaStudioName == other.viaStudioName &&
          assigneeId == other.assigneeId &&
          assigneeName == other.assigneeName;

  @override
  int get hashCode => Object.hashAll([
        bookingId,
        subjectType,
        subjectId,
        customerId,
        photographerId,
        serviceId,
        serviceName,
        bookingDay,
        verdict,
        hits,
        intensity,
        Object.hashAll(reasons),
        Object.hashAll(studioReasons),
        text,
        photoPostId,
        createdAt,
        viaStudioId,
        viaStudioName,
        assigneeId,
        assigneeName,
      ]);
}

@immutable
class ReviewPhoto {
  const ReviewPhoto({
    required this.url,
    required this.storagePath,
    this.blurHash,
    this.width,
    this.height,
  });

  final String url;
  final String storagePath;
  final String? blurHash;
  final int? width;
  final int? height;

  Map<String, dynamic> toMap() => {
        'url': url,
        'storagePath': storagePath,
        if (blurHash != null) 'blurHash': blurHash,
        if (width != null) 'w': width,
        if (height != null) 'h': height,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReviewPhoto &&
          url == other.url &&
          storagePath == other.storagePath &&
          blurHash == other.blurHash &&
          width == other.width &&
          height == other.height;

  @override
  int get hashCode =>
      Object.hash(url, storagePath, blurHash, width, height);
}

@immutable
class ReviewPage {
  const ReviewPage({
    required this.items,
    this.next,
    this.hasMore = false,
  });

  /// The wire form (`ReviewPage`): `next` is the opaque cursor, null on the
  /// last page. A row that cannot be read is left out.
  factory ReviewPage.fromJson(Map<String, dynamic> json) =>
      reviewPageFromJson(json);

  final List<Review> items;

  /// Opaque cursor of the next page (pass it as `after`); null on the last one.
  final String? next;
  final bool hasMore;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReviewPage &&
          listEquals(items, other.items) &&
          next == other.next &&
          hasMore == other.hasMore;

  @override
  int get hashCode => Object.hash(Object.hashAll(items), next, hasMore);
}
