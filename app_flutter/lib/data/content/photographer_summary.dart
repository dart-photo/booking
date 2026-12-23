import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/content/provider_type.dart';

/// What a card or a ranking needs to know about a photographer. Built from the
/// public `users/{uid}` and `photographers/{uid}` documents.
class PhotographerSummary {
  const PhotographerSummary({
    required this.id,
    required this.displayName,
    this.avatarUrl,
    this.coverUrl,
    this.verified = false,
    this.businessVerified = false,
    this.acceptingOrders = false,
    this.specialtyIds = const [],
    this.styleIds = const [],
    this.areaLabel,
    this.lat,
    this.lng,
    this.reviewCount = 0,
    this.tomatoCount = 0,
    this.brickCount = 0,
    this.tomatoPct = 0,
    this.score = 0,
    this.completedCount = 0,
    this.responseMinutes,
    this.acceptanceRatePct,
    this.startingPriceVnd,
    this.hasDayPricing = false,
    this.nextFreeDate,
    this.createdAt,
    this.providerType = ProviderType.individual,
    this.approvedAwardCount = 0,
    this.studioDistrict,
    this.hiddenFromDiscovery = false,
    this.deletionPending = false,
    this.studioId,
    this.memberCount = 0,
    this.assignableMembers,
  });

  final String id;
  final String displayName;
  final String? avatarUrl;
  final String? coverUrl;
  final bool verified;

  /// A studio whose business record staff approved (S21.04): with [verified]
  /// it earns the gold Studio seal instead of the blue tick (#135 Decision 17).
  final bool businessVerified;

  /// True when the provider can be booked (verified and onboarded); set by the
  /// server. Closed providers show "Chưa nhận đơn" and are left out of Find.
  final bool acceptingOrders;

  /// Taxonomy codes (`portrait`, `wedding`, ...), strongest first.
  final List<String> specialtyIds;

  /// Style codes (`natural_light`, `film`, ...).
  final List<String> styleIds;

  /// City or district shown on cards, e.g. "Quận 1".
  final String? areaLabel;

  /// Centre of the service area; null when the photographer has not set one.
  final double? lat;
  final double? lng;

  /// Tomato and brick reviews; [reviewCount] is their sum.
  final int reviewCount;
  final int tomatoCount;
  final int brickCount;

  /// Share of tomatoes, integer 0..100 (0 without reviews). Show it only when
  /// [hasTomatoPct].
  final int tomatoPct;

  /// Mean signed intensity, -1..1 (0 without reviews); what rankings use.
  final double score;
  final int completedCount;

  /// Median reply time in minutes, when known.
  final int? responseMinutes;

  /// Share of the requests of the last 90 days the photographer accepted,
  /// 0–100; null below five closed requests (server-written, #430).
  final int? acceptanceRatePct;

  /// Integer VND, the lowest price of the cheapest active package or of one of
  /// its price series that still has a next occurrence (`startingPrice`,
  /// server-written; R9).
  final int? startingPriceVnd;

  /// True when an active package has a price rule with a next occurrence
  /// (`hasDayPricing`, server-written; #316): the card shows a "giá theo
  /// ngày" tag. [startingPriceVnd] already counts those rules.
  final bool hasDayPricing;

  /// First free day as `yyyy-MM-dd` (Vietnam calendar day), computed by the
  /// server into `stats.nextFreeDate`.
  final String? nextFreeDate;
  final DateTime? createdAt;

  /// Individual (default), artist (NAG tier) or studio.
  final ProviderType providerType;
  final int approvedAwardCount;

  /// Public district of a studio; the full address stays private.
  final String? studioDistrict;

  /// True when the photographer has hidden their profile from Find and suggestions (#205).
  final bool hiddenFromDiscovery;

  /// True while account deletion is pending (30-day restore window, #205).
  final bool deletionPending;

  /// The studio this photographer is an active member of (public,
  /// server-written; #136 Decision 2); null when independent.
  final String? studioId;

  /// A studio's active members (server-written); 0 for everyone else.
  final int memberCount;

  /// A studio's members it can assign today (verified, not being deleted);
  /// null when the server has not written it yet, and always null for
  /// non-studios.
  final int? assignableMembers;

  /// A studio nobody can shoot for: every day of it is full (S04.02) and it
  /// has no next free day. Without [assignableMembers] the member count
  /// decides.
  bool get hasNoAssignableMembers =>
      providerType == ProviderType.studio &&
      (assignableMembers ?? memberCount) == 0;

  bool get hasReviews => reviewCount > 0;
  bool get hasTomatoPct => reviewCount >= kTomatoPctMinReviews;
  bool get hasGeo => lat != null && lng != null;
  String? get heroUrl => coverUrl ?? avatarUrl;
  DateTime? get nextFreeDay =>
      nextFreeDate == null ? null : parseDayKey(nextFreeDate!);
}
