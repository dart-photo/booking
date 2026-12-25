// lib/data/partner/partner.dart
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';

/// Specialty of a partner provider (makeup, transport, outfit, other).
enum PartnerKind {
  makeup,
  transport,
  outfit,
  other;

  static PartnerKind? fromCode(Object? v) {
    for (final k in values) {
      if (k.name == v) return k;
    }
    return null;
  }
}

/// Lifecycle status of a photographer–partner link.
enum PartnerLinkStatus {
  invited,
  active,
  declined,
  ended;

  static PartnerLinkStatus? fromCode(Object? v) {
    for (final s in values) {
      if (s.name == v) return s;
    }
    return null;
  }
}

/// A partner's own profile (`PartnerProfileView`).
class PartnerProfile {
  const PartnerProfile({
    required this.userId,
    required this.kind,
    this.headline,
    required this.verified,
    required this.suspended,
    this.suspendedReason,
    required this.createdAt,
    required this.updatedAt,
  });

  final String userId;
  final PartnerKind kind;
  final String? headline;
  final bool verified;
  final bool suspended;
  final String? suspendedReason;
  final DateTime createdAt;
  final DateTime updatedAt;
}

/// A link between a photographer and a partner (`PartnerLinkView`).
class PartnerLink {
  const PartnerLink({
    required this.id,
    required this.photographerId,
    required this.partnerId,
    this.photographerName,
    this.photographerAvatarUrl,
    this.partnerName,
    this.partnerAvatarUrl,
    this.partnerKind,
    required this.status,
    required this.invitedAt,
    this.respondedAt,
    this.endedAt,
    this.endedBy,
    required this.updatedAt,
  });

  final String id;
  final String photographerId;
  final String partnerId;
  final String? photographerName;
  final String? photographerAvatarUrl;
  final String? partnerName;
  final String? partnerAvatarUrl;
  final PartnerKind? partnerKind;
  final PartnerLinkStatus status;
  final DateTime invitedAt;
  final DateTime? respondedAt;
  final DateTime? endedAt;
  final String? endedBy;
  final DateTime updatedAt;
}

/// Active verified partner linked to a photographer (`PhotographerPartnerSummary`).
class PhotographerPartnerSummary {
  const PhotographerPartnerSummary({
    required this.partnerId,
    required this.name,
    this.avatarUrl,
    required this.kind,
    this.headline,
    required this.verified,
    required this.tomatoPct,
    required this.reviewCount,
  });

  final String partnerId;
  final String name;
  final String? avatarUrl;
  final PartnerKind kind;
  final String? headline;
  final bool verified;
  final int tomatoPct;
  final int reviewCount;
}

/// One booking item in a partner's earnings summary.
class PartnerEarningItem {
  const PartnerEarningItem({
    required this.bookingId,
    required this.day,
    required this.amountVnd,
    required this.grossVnd,
    required this.refundedVnd,
    required this.releasedVnd,
    required this.status,
  });

  final String bookingId;
  final String day;
  final int amountVnd;
  final int grossVnd;
  final int refundedVnd;
  final int releasedVnd;
  final String status;
}

/// Summary of a partner's earnings across bookings (`PartnerEarningsSummary`).
class PartnerEarningsSummary {
  const PartnerEarningsSummary({
    required this.heldVnd,
    required this.releasedVnd,
    required this.refundedVnd,
    required this.items,
  });

  static const empty = PartnerEarningsSummary(
    heldVnd: 0,
    releasedVnd: 0,
    refundedVnd: 0,
    items: <PartnerEarningItem>[],
  );

  final int heldVnd;
  final int releasedVnd;
  final int refundedVnd;
  final List<PartnerEarningItem> items;
}

/// Result of cancelling a partner add-on line on a paid booking.
class CancelPartnerLineResult {
  const CancelPartnerLineResult({
    required this.refundAmount,
    required this.shares,
  });

  final int refundAmount;
  final List<BookingPartyShare> shares;
}

/// Result of adding a partner add-on line after payment (top-up payment).
class AddPartnerLineResult {
  const AddPartnerLineResult({
    required this.paymentId,
    required this.amount,
    required this.checkout,
  });

  final String paymentId;
  final int amount;
  final BookingCheckout checkout;
}
