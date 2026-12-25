import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/ads/ad_network.dart';
import 'package:photobooking/data/ads/ads_policy.dart';
import 'package:photobooking/data/ads/ads_providers.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/data/ads/sponsored_ad_repository.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/contact/external_launcher.dart';

import 'screen_host.dart';

const testBannerUnit = 'ca-app-pub-3940256099942544/6300978111';
const testRewardedUnit = 'ca-app-pub-3940256099942544/5224354917';

/// An `ads` policy with both slots on; AdMob fallbacks as given.
AdsPolicy adsOn({
  bool waiting = true,
  bool unlock = true,
  bool waitingFallback = false,
  bool unlockFallback = false,
  int freeCount = 5,
  int batchSize = 5,
  bool withUnits = true,
}) => AdsPolicy.parse({
  'enabled': true,
  'waiting': {'enabled': waiting, 'admobFallback': waitingFallback},
  'unlock': {
    'enabled': unlock,
    'freeCount': freeCount,
    'batchSize': batchSize,
    'admobFallback': unlockFallback,
  },
  'admob': {
    'androidBannerUnitId': withUnits ? testBannerUnit : null,
    'iosBannerUnitId': withUnits ? testBannerUnit : null,
    'androidRewardedUnitId': withUnits ? testRewardedUnit : null,
    'iosRewardedUnitId': withUnits ? testRewardedUnit : null,
  },
});

SponsoredAd sponsoredAd({
  String id = 'sad_1',
  SponsoredSlot slot = SponsoredSlot.waiting,
  SponsoredTarget target = const SponsoredTarget.profile('ph_studio'),
  String? body = 'Giảm 10% khi đặt kèm thợ',
}) => SponsoredAd(
  id: id,
  slot: slot,
  sponsorKind: 'studio',
  sponsorName: 'Studio Ánh Dương',
  title: 'Studio chụp ảnh gia đình',
  body: body,
  imageUrl: 'https://media.nag.test/sponsored/$id.jpg',
  ctaLabel: 'Xem studio',
  target: target,
);

/// An [AdNetwork] whose banner is a static box and whose rewarded ad answers
/// [rewardEarned]; it keeps the last banner's onFailed so a test can fail it.
class TestAdNetwork implements AdNetwork {
  TestAdNetwork({this.rewardEarned = false});

  bool rewardEarned;
  final bannerUnits = <String>[];
  final rewardedUnits = <String>[];
  VoidCallback? failBanner;

  @override
  Future<void> init() async {}

  @override
  Widget? banner(String unitId, {required VoidCallback onFailed}) {
    bannerUnits.add(unitId);
    failBanner = onFailed;
    return const SizedBox(key: Key('fake-banner'), width: 320, height: 50);
  }

  @override
  Future<bool> showRewarded(String unitId) async {
    rewardedUnits.add(unitId);
    return rewardEarned;
  }
}

class AdsWorld {
  AdsWorld({AdsPolicy? policy, SponsoredAd? next, TestAdNetwork? network})
    : policy = policy ?? adsOn(),
      repo = FakeSponsoredAdRepository(next: next),
      network = network ?? TestAdNetwork();

  final AdsPolicy policy;
  final FakeSponsoredAdRepository repo;
  final TestAdNetwork network;
  final launcher = FakeExternalLauncher();

  /// The ad providers only, for a screen world that already overrides the
  /// external launcher (S05.02, S13.03, S02.06, S02.07).
  List<Override> get adOverrides => [
    adsPolicyProvider.overrideWithValue(policy),
    sponsoredAdRepositoryProvider.overrideWithValue(repo),
    adNetworkProvider.overrideWithValue(network),
  ];

  List<Override> get overrides => [
    ...adOverrides,
    externalLauncherProvider.overrideWithValue(launcher),
  ];

  /// [home] at `/`, a stub profile at `/u/:uid`.
  Widget app(Widget home) => screenRouterApp(
    overrides: overrides,
    router: GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => home),
        GoRoute(
          path: '/u/:uid',
          builder: (_, s) =>
              Scaffold(body: Text('profile ${s.pathParameters['uid']}')),
        ),
      ],
    ),
  );
}
