import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/ads/ad_network.dart';
import 'package:photobooking/data/ads/ads_policy.dart';
import 'package:photobooking/data/ads/ads_providers.dart';
import 'package:photobooking/data/ads/google_mobile_ad_network.dart';

AdsPolicy _policy({
  bool enabled = true,
  bool waitingFallback = false,
  bool unlockFallback = false,
}) => AdsPolicy.parse({
  'enabled': enabled,
  'waiting': {'enabled': true, 'admobFallback': waitingFallback},
  'unlock': {'enabled': true, 'admobFallback': unlockFallback},
});

void main() {
  test('NoAdNetwork: banner is null and showRewarded false', () async {
    const n = NoAdNetwork();
    await n.init();
    expect(
      n.banner('ca-app-pub-3940256099942544/6300978111', onFailed: () {}),
      isNull,
    );
    expect(
      await n.showRewarded('ca-app-pub-3940256099942544/5224354917'),
      isFalse,
    );
  });

  group('adNetworkFor', () {
    test('ads off → NoAdNetwork on every platform', () {
      for (final p in TargetPlatform.values) {
        expect(adNetworkFor(AdsPolicy.off, p), isA<NoAdNetwork>());
      }
    });

    test('ads on without an AdMob fallback → NoAdNetwork', () {
      expect(
        adNetworkFor(_policy(), TargetPlatform.android),
        isA<NoAdNetwork>(),
      );
    });

    test('master switch off wins over the fallbacks', () {
      expect(
        adNetworkFor(
          _policy(enabled: false, waitingFallback: true, unlockFallback: true),
          TargetPlatform.iOS,
        ),
        isA<NoAdNetwork>(),
      );
    });

    test('a fallback on Android or iOS → GoogleMobileAdNetwork', () {
      for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
        expect(
          adNetworkFor(_policy(waitingFallback: true), p),
          isA<GoogleMobileAdNetwork>(),
        );
        expect(
          adNetworkFor(_policy(unlockFallback: true), p),
          isA<GoogleMobileAdNetwork>(),
        );
      }
    });

    test('other platforms → NoAdNetwork', () {
      for (final p in [
        TargetPlatform.macOS,
        TargetPlatform.linux,
        TargetPlatform.windows,
        TargetPlatform.fuchsia,
      ]) {
        expect(
          adNetworkFor(_policy(waitingFallback: true, unlockFallback: true), p),
          isA<NoAdNetwork>(),
        );
      }
    });
  });

  test('adNetworkProvider is NoAdNetwork when ads are off', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(adNetworkProvider), isA<NoAdNetwork>());
  });

  group('LazyInitAdNetwork', () {
    test('initialises the inner network once, on first use only', () async {
      final inner = _CountingAdNetwork();
      final lazy = LazyInitAdNetwork(inner);
      expect(inner.inits, 0);
      lazy.banner('u', onFailed: () {});
      await Future<void>.delayed(Duration.zero);
      await lazy.showRewarded('u');
      await lazy.showRewarded('u');
      expect(inner.inits, 1);
      expect(inner.rewarded, 2);
    });

    test('a failing init reads as no-fill', () async {
      final lazy = LazyInitAdNetwork(_CountingAdNetwork(failInit: true));
      expect(await lazy.showRewarded('u'), isFalse);
    });
  });
}

class _CountingAdNetwork implements AdNetwork {
  _CountingAdNetwork({this.failInit = false});
  final bool failInit;
  int inits = 0;
  int rewarded = 0;

  @override
  Future<void> init() async {
    inits++;
    if (failInit) throw StateError('no sdk');
  }

  @override
  Widget? banner(String unitId, {required VoidCallback onFailed}) => null;

  @override
  Future<bool> showRewarded(String unitId) async {
    rewarded++;
    return true;
  }
}
