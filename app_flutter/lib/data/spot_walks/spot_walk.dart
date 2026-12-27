// lib/data/spot_walks/spot_walk.dart
import 'package:flutter/foundation.dart';

/// What a recorded walk is for.
enum SpotWalkKind {
  newSpot('new_spot'),
  fillGap('fill_gap'),

  /// The border of a spot recorded again. The app never sends it, but the
  /// server answers it for a [fillGap] of a spot that lacks nothing any more.
  refineBorder('refine_border');

  const SpotWalkKind(this.code);
  final String code;

  static SpotWalkKind? tryParse(String code) =>
      values.where((k) => k.code == code).firstOrNull;
}

/// Where a walk is after it was sent; decided by the server.
enum SpotWalkStatus {
  processing('processing'),
  published('published'),
  needsReview('needs_review'),
  rejected('rejected'),
  removed('removed');

  const SpotWalkStatus(this.code);
  final String code;

  static SpotWalkStatus? tryParse(String code) =>
      values.where((s) => s.code == code).firstOrNull;
}

/// Why a walk was rejected or removed.
enum SpotWalkReason {
  tooShort('too_short'),
  poorGps('poor_gps'),
  notWalking('not_walking'),
  tooLarge('too_large'),
  outsideArea('outside_area'),
  alreadyExists('already_exists'),
  contentNotAllowed('content_not_allowed'),
  notPublicPlace('not_public_place'),
  other('other');

  const SpotWalkReason(this.code);
  final String code;

  /// A code this build does not know reads as [other].
  static SpotWalkReason parse(String code) =>
      values.where((r) => r.code == code).firstOrNull ?? other;
}

/// The state of the fee reward a published walk earned.
enum FeeRewardStatus {
  available('available'),
  reserved('reserved'),
  used('used'),
  revoked('revoked');

  const FeeRewardStatus(this.code);
  final String code;

  static FeeRewardStatus? tryParse(String code) =>
      values.where((s) => s.code == code).firstOrNull;
}

/// One of my walks as the server tells it. Never carries the track.
@immutable
class SpotWalk {
  const SpotWalk({
    required this.id,
    required this.kind,
    required this.status,
    required this.createdAt,
    this.clientId,
    this.name,
    this.targetSpotId,
    this.reason,
    this.existingSpotId,
    this.spotId,
    this.processedAt,
    this.reward,
  });

  final String id;

  /// The id the recording had on the phone that sent it.
  final String? clientId;
  final SpotWalkKind kind;
  final SpotWalkStatus status;

  /// The new spot's name; for a fill, the target spot's.
  final String? name;
  final String? targetSpotId;
  final SpotWalkReason? reason;

  /// With [SpotWalkReason.alreadyExists]: the spot that covers the place.
  final String? existingSpotId;

  /// The spot the walk made or completed; null until it is published.
  final String? spotId;
  final DateTime createdAt;
  final DateTime? processedAt;

  /// Null when the walk earned no reward.
  final FeeRewardStatus? reward;

  Object get _props => (
    id,
    clientId,
    kind,
    status,
    name,
    targetSpotId,
    reason,
    existingSpotId,
    spotId,
    createdAt,
    processedAt,
    reward,
  );

  @override
  bool operator ==(Object other) => other is SpotWalk && other._props == _props;

  @override
  int get hashCode => _props.hashCode;

  /// The name and the spots say where the user walked, so they stay out.
  @override
  String toString() => 'SpotWalk(<redacted>)';
}

/// A page of my walks, newest first.
@immutable
class SpotWalkPage {
  const SpotWalkPage({required this.items, this.next});

  final List<SpotWalk> items;

  /// The cursor of the page after this one; null on the last page.
  final String? next;

  @override
  bool operator ==(Object other) =>
      other is SpotWalkPage &&
      other.next == next &&
      listEquals(other.items, items);

  @override
  int get hashCode => Object.hash(next, Object.hashAll(items));
}

/// My fee rewards, counted by the server.
@immutable
class MyFeeRewards {
  const MyFeeRewards({
    required this.available,
    required this.grantedThisMonth,
    required this.monthlyCap,
    required this.active,
  });

  /// Rewards waiting for an order.
  final int available;

  /// Rewards granted this Vietnam month, whatever their status.
  final int grantedThisMonth;
  final int monthlyCap;

  /// The platform takes a fee now, so an order can use a reward.
  final bool active;

  /// A cap of 0 means the server gives no rewards.
  bool get enabled => monthlyCap > 0;

  bool get monthFull => enabled && grantedThisMonth >= monthlyCap;

  @override
  bool operator ==(Object other) =>
      other is MyFeeRewards &&
      other.available == available &&
      other.grantedThisMonth == grantedThisMonth &&
      other.monthlyCap == monthlyCap &&
      other.active == active;

  @override
  int get hashCode =>
      Object.hash(available, grantedThisMonth, monthlyCap, active);
}

/// A spot holding the point that was looked up.
@immutable
class SpotLookupHit {
  const SpotLookupHit({
    required this.spotId,
    required this.name,
    required this.walkNeeded,
    required this.byBorder,
  });

  final String spotId;
  final String name;

  /// The spot still lacks an outline or a path.
  final bool walkNeeded;

  /// True: the point is inside the border; false: the spot has no border and
  /// its circle holds the point.
  final bool byBorder;

  @override
  bool operator ==(Object other) =>
      other is SpotLookupHit &&
      other.spotId == spotId &&
      other.name == name &&
      other.walkNeeded == walkNeeded &&
      other.byBorder == byBorder;

  @override
  int get hashCode => Object.hash(spotId, name, walkNeeded, byBorder);

  /// It says where the user stands.
  @override
  String toString() => 'SpotLookupHit(<redacted>)';
}
