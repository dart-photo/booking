// lib/data/ads/ads_providers.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/ads/ad_network.dart';
import 'package:photobooking/data/ads/ads_policy.dart';
import 'package:photobooking/data/ads/google_mobile_ad_network.dart';
import 'package:photobooking/data/ads/http_sponsored_ad_repository.dart';
import 'package:photobooking/data/ads/sponsored_ad_repository.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/http/api_providers.dart';

/// The `ads` section of `GET /v1/config` (#431); [AdsPolicy.off] when it is
/// missing or malformed. Read once per launch like the rest of the config.
final adsPolicyProvider = Provider<AdsPolicy>(
  (_) => AdsPolicy.fromConfig(AppConfig.current),
);

final sponsoredAdRepositoryProvider = Provider<SponsoredAdRepository>(
  (ref) => HttpSponsoredAdRepository(ref.watch(apiClientProvider)),
);

/// AdMob only when the policy allows an AdMob fallback on some slot and the
/// platform is Android or iOS; otherwise no third-party ads at all.
AdNetwork adNetworkFor(AdsPolicy policy, TargetPlatform platform) {
  final wanted =
      policy.enabled &&
      (policy.waiting.admobFallback || policy.unlock.admobFallback);
  final mobile =
      platform == TargetPlatform.android || platform == TargetPlatform.iOS;
  return wanted && mobile ? const GoogleMobileAdNetwork() : const NoAdNetwork();
}

/// The ad network for this launch. AdMob starts on its first ad, not in
/// `main.dart`, so a launch that shows no ad never starts the SDK.
final adNetworkProvider = Provider<AdNetwork>((ref) {
  final network = adNetworkFor(
    ref.watch(adsPolicyProvider),
    defaultTargetPlatform,
  );
  return network is NoAdNetwork ? network : LazyInitAdNetwork(network);
});
