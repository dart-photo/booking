// lib/data/ads/ad_network.dart
import 'dart:async';

import 'package:flutter/widgets.dart';

/// The third-party ad network behind the internal sponsors (#431). Only
/// `GoogleMobileAdNetwork` talks to AdMob; tests and builds with AdMob off use
/// [NoAdNetwork]. Ads never block the user: every failure reads as no-fill.
abstract class AdNetwork {
  /// Starts the SDK; called lazily on first use, never at app start.
  Future<void> init();

  /// A fixed 320×50 banner for [unitId], or null when this network shows
  /// none. [onFailed] fires when the banner cannot load, so the slot collapses.
  Widget? banner(String unitId, {required VoidCallback onFailed});

  /// Shows a rewarded ad: true when the reward was earned, false on no-fill,
  /// error or dismissal before the reward.
  Future<bool> showRewarded(String unitId);
}

/// No ads: no banner and no rewarded ad.
class NoAdNetwork implements AdNetwork {
  const NoAdNetwork();

  @override
  Future<void> init() async {}

  @override
  Widget? banner(String unitId, {required VoidCallback onFailed}) => null;

  @override
  Future<bool> showRewarded(String unitId) async => false;
}

/// Starts [inner] once, on its first banner or rewarded ad, so a launch that
/// never reaches an ad slot never starts the SDK.
class LazyInitAdNetwork implements AdNetwork {
  LazyInitAdNetwork(this.inner);

  final AdNetwork inner;
  Future<void>? _ready;

  @override
  Future<void> init() => _ready ??= inner.init();

  @override
  Widget? banner(String unitId, {required VoidCallback onFailed}) {
    // The banner reports its own load failure; a failed start shows up there.
    unawaited(init().catchError((Object e) => debugPrint('ads init: $e')));
    return inner.banner(unitId, onFailed: onFailed);
  }

  @override
  Future<bool> showRewarded(String unitId) async {
    try {
      await init();
      return await inner.showRewarded(unitId);
    } catch (e) {
      debugPrint('rewarded ad failed: $e');
      return false;
    }
  }
}
