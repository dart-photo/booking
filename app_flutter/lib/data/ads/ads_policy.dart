// lib/data/ads/ads_policy.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/config/app_config.dart';

/// The `waiting` slot switches: S05.02 while a paid booking is `requested`
/// and S13.03 (#431).
@immutable
class AdsWaitingPolicy {
  const AdsWaitingPolicy({required this.enabled, required this.admobFallback});

  final bool enabled;

  /// Show an AdMob banner when no internal sponsor is live.
  final bool admobFallback;

  @override
  bool operator ==(Object other) =>
      other is AdsWaitingPolicy &&
      other.enabled == enabled &&
      other.admobFallback == admobFallback;

  @override
  int get hashCode => Object.hash(enabled, admobFallback);
}

/// The `unlock` gate of S02.06/S02.07: [freeCount] photographers free, then
/// one ad per [batchSize] more (#431).
@immutable
class AdsUnlockPolicy {
  const AdsUnlockPolicy({
    required this.enabled,
    required this.freeCount,
    required this.batchSize,
    required this.admobFallback,
  });

  final bool enabled;
  final int freeCount;
  final int batchSize;

  /// Show an AdMob rewarded ad when no internal sponsor is live.
  final bool admobFallback;

  @override
  bool operator ==(Object other) =>
      other is AdsUnlockPolicy &&
      other.enabled == enabled &&
      other.freeCount == freeCount &&
      other.batchSize == batchSize &&
      other.admobFallback == admobFallback;

  @override
  int get hashCode => Object.hash(enabled, freeCount, batchSize, admobFallback);
}

/// AdMob ad unit ids per platform; null when staff has not set a valid one.
@immutable
class AdsAdmobUnits {
  const AdsAdmobUnits({
    required this.androidBannerUnitId,
    required this.iosBannerUnitId,
    required this.androidRewardedUnitId,
    required this.iosRewardedUnitId,
  });

  final String? androidBannerUnitId;
  final String? iosBannerUnitId;
  final String? androidRewardedUnitId;
  final String? iosRewardedUnitId;

  /// The banner unit of [platform]; null off Android and iOS.
  String? bannerFor(TargetPlatform platform) => switch (platform) {
    TargetPlatform.android => androidBannerUnitId,
    TargetPlatform.iOS => iosBannerUnitId,
    _ => null,
  };

  /// The rewarded unit of [platform]; null off Android and iOS.
  String? rewardedFor(TargetPlatform platform) => switch (platform) {
    TargetPlatform.android => androidRewardedUnitId,
    TargetPlatform.iOS => iosRewardedUnitId,
    _ => null,
  };

  @override
  bool operator ==(Object other) =>
      other is AdsAdmobUnits &&
      other.androidBannerUnitId == androidBannerUnitId &&
      other.iosBannerUnitId == iosBannerUnitId &&
      other.androidRewardedUnitId == androidRewardedUnitId &&
      other.iosRewardedUnitId == iosRewardedUnitId;

  @override
  int get hashCode => Object.hash(
    androidBannerUnitId,
    iosBannerUnitId,
    androidRewardedUnitId,
    iosRewardedUnitId,
  );
}

/// Ads direction C (#431): where ads may show, from the `ads` section of
/// `GET /v1/config`. Mirrors booking-be `packages/domain/src/ads.ts`
/// (`adsPolicyOf`); everything is off until staff turns it on (S23.22).
@immutable
class AdsPolicy {
  const AdsPolicy({
    required this.enabled,
    required this.waiting,
    required this.unlock,
    required this.admob,
  });

  /// No slot, no gate and no AdMob.
  static const off = AdsPolicy(
    enabled: false,
    waiting: AdsWaitingPolicy(enabled: false, admobFallback: false),
    unlock: AdsUnlockPolicy(
      enabled: false,
      freeCount: 5,
      batchSize: 5,
      admobFallback: false,
    ),
    admob: AdsAdmobUnits(
      androidBannerUnitId: null,
      iosBannerUnitId: null,
      androidRewardedUnitId: null,
      iosRewardedUnitId: null,
    ),
  );

  static const _minCount = 1;
  static const _maxCount = 50;
  static final _unitId = RegExp(r'^ca-app-pub-\d{16}/\d{10}$');

  /// Master switch.
  final bool enabled;
  final AdsWaitingPolicy waiting;
  final AdsUnlockPolicy unlock;
  final AdsAdmobUnits admob;

  /// The waiting slot may show.
  bool get waitingOn => enabled && waiting.enabled;

  /// The unlock gate applies.
  bool get unlockOn => enabled && unlock.enabled;

  /// Parses the `ads` section field by field: a missing, mistyped or
  /// out-of-range field reads its [off] value, so a typo never shows an ad.
  static AdsPolicy parse(Object? raw) {
    if (raw is! Map) return off;
    final w = raw['waiting'];
    final u = raw['unlock'];
    final a = raw['admob'];
    return AdsPolicy(
      enabled: _bool(raw['enabled'], off.enabled),
      waiting: w is Map
          ? AdsWaitingPolicy(
              enabled: _bool(w['enabled'], off.waiting.enabled),
              admobFallback: _bool(
                w['admobFallback'],
                off.waiting.admobFallback,
              ),
            )
          : off.waiting,
      unlock: u is Map
          ? AdsUnlockPolicy(
              enabled: _bool(u['enabled'], off.unlock.enabled),
              freeCount: _count(u['freeCount'], off.unlock.freeCount),
              batchSize: _count(u['batchSize'], off.unlock.batchSize),
              admobFallback: _bool(
                u['admobFallback'],
                off.unlock.admobFallback,
              ),
            )
          : off.unlock,
      admob: a is Map
          ? AdsAdmobUnits(
              androidBannerUnitId: _unit(a['androidBannerUnitId']),
              iosBannerUnitId: _unit(a['iosBannerUnitId']),
              androidRewardedUnitId: _unit(a['androidRewardedUnitId']),
              iosRewardedUnitId: _unit(a['iosRewardedUnitId']),
            )
          : off.admob,
    );
  }

  /// The section of [config]; [off] when the server sends none.
  static AdsPolicy fromConfig(AppConfig config) => parse(config.section('ads'));

  static bool _bool(Object? v, bool fallback) => v is bool ? v : fallback;

  static int _count(Object? v, int fallback) =>
      v is int && v >= _minCount && v <= _maxCount ? v : fallback;

  static String? _unit(Object? v) =>
      v is String && _unitId.hasMatch(v) ? v : null;

  @override
  bool operator ==(Object other) =>
      other is AdsPolicy &&
      other.enabled == enabled &&
      other.waiting == waiting &&
      other.unlock == unlock &&
      other.admob == admob;

  @override
  int get hashCode => Object.hash(enabled, waiting, unlock, admob);
}
