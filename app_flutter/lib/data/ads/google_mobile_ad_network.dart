// lib/data/ads/google_mobile_ad_network.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'package:photobooking/data/ads/ad_network.dart';

/// AdMob behind [AdNetwork] (#431): the only file that imports
/// `google_mobile_ads` (pinned by test/lint/google_mobile_ads_isolation_test.dart).
/// Requests are non-personalised only, so the app asks for no tracking
/// permission and keeps `NSPrivacyTracking` false.
class GoogleMobileAdNetwork implements AdNetwork {
  const GoogleMobileAdNetwork({this.loadTimeout = const Duration(seconds: 10)});

  /// A rewarded ad that has not loaded by then reads as no-fill.
  final Duration loadTimeout;

  static const _request = AdRequest(nonPersonalizedAds: true);

  @override
  Future<void> init() => MobileAds.instance.initialize();

  @override
  Widget? banner(String unitId, {required VoidCallback onFailed}) =>
      _AdMobBanner(unitId: unitId, onFailed: onFailed);

  @override
  Future<bool> showRewarded(String unitId) async {
    try {
      final ad = await _loadRewarded(unitId);
      if (ad == null) return false;
      final done = Completer<bool>();
      var earned = false;
      ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
        onAdDismissedFullScreenContent: (a) {
          a.dispose();
          if (!done.isCompleted) done.complete(earned);
        },
        onAdFailedToShowFullScreenContent: (a, error) {
          a.dispose();
          if (!done.isCompleted) done.complete(false);
        },
      );
      await ad.show(onUserEarnedReward: (_, _) => earned = true);
      return await done.future;
    } catch (e) {
      debugPrint('rewarded ad failed: $e');
      return false;
    }
  }

  Future<RewardedAd?> _loadRewarded(String unitId) async {
    final loaded = Completer<RewardedAd?>();
    // One-shot timer (no polling): a late ad is disposed when it arrives.
    final timeout = Timer(loadTimeout, () {
      if (!loaded.isCompleted) loaded.complete(null);
    });
    await RewardedAd.load(
      adUnitId: unitId,
      request: _request,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (loaded.isCompleted) {
            ad.dispose();
          } else {
            loaded.complete(ad);
          }
        },
        onAdFailedToLoad: (error) {
          if (!loaded.isCompleted) loaded.complete(null);
        },
      ),
    );
    final ad = await loaded.future;
    timeout.cancel();
    return ad;
  }
}

/// A 320×50 AdMob banner; empty until it loads, and [onFailed] on a load
/// error so the slot around it collapses.
class _AdMobBanner extends StatefulWidget {
  const _AdMobBanner({required this.unitId, required this.onFailed});

  final String unitId;
  final VoidCallback onFailed;

  @override
  State<_AdMobBanner> createState() => _AdMobBannerState();
}

class _AdMobBannerState extends State<_AdMobBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ad = BannerAd(
      adUnitId: widget.unitId,
      size: AdSize.banner,
      request: GoogleMobileAdNetwork._request,
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          _ad = null;
          if (mounted) widget.onFailed();
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    return SizedBox(
      width: 320,
      height: 50,
      child: _loaded && ad != null ? AdWidget(ad: ad) : null,
    );
  }
}
