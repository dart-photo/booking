// lib/data/ads/ads_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/ads/ads_policy.dart';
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
