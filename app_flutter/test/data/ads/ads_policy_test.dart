import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/ads/ads_policy.dart';
import 'package:photobooking/data/ads/ads_providers.dart';
import 'package:photobooking/data/config/app_config.dart';

const _unit = 'ca-app-pub-3940256099942544/6300978111';
const _rewarded = 'ca-app-pub-3940256099942544/5224354917';

Map<String, Object?> _full() => {
  'enabled': true,
  'waiting': {'enabled': true, 'admobFallback': true},
  'unlock': {
    'enabled': true,
    'freeCount': 7,
    'batchSize': 3,
    'admobFallback': false,
  },
  'admob': {
    'androidBannerUnitId': _unit,
    'iosBannerUnitId': _unit,
    'androidRewardedUnitId': _rewarded,
    'iosRewardedUnitId': null,
  },
};

void main() {
  group('AdsPolicy.parse', () {
    test("today's config.json (no ads section) reads AdsPolicy.off", () {
      final json = jsonDecode(
        File('test/data/contracts/config.json').readAsStringSync(),
      );
      final config = AppConfig.fromJson(json);
      expect(config.section('ads'), isNull);
      expect(AdsPolicy.fromConfig(config), AdsPolicy.off);
      expect(AdsPolicy.off.enabled, isFalse);
      expect(AdsPolicy.off.waitingOn, isFalse);
      expect(AdsPolicy.off.unlockOn, isFalse);
      expect(AdsPolicy.off.unlock.freeCount, 5);
      expect(AdsPolicy.off.unlock.batchSize, 5);
      expect(AdsPolicy.off.admob.androidBannerUnitId, isNull);
    });

    test('a missing or malformed section reads off', () {
      for (final raw in [null, 'x', 3, <Object?>[], <String, Object?>{}]) {
        expect(AdsPolicy.parse(raw), AdsPolicy.off, reason: '$raw');
      }
    });

    test('parses a full section', () {
      final p = AdsPolicy.parse(_full());
      expect(p.enabled, isTrue);
      expect(p.waiting.enabled, isTrue);
      expect(p.waiting.admobFallback, isTrue);
      expect(p.unlock.enabled, isTrue);
      expect(p.unlock.freeCount, 7);
      expect(p.unlock.batchSize, 3);
      expect(p.unlock.admobFallback, isFalse);
      expect(p.admob.androidBannerUnitId, _unit);
      expect(p.admob.iosBannerUnitId, _unit);
      expect(p.admob.androidRewardedUnitId, _rewarded);
      expect(p.admob.iosRewardedUnitId, isNull);
      expect(p.waitingOn, isTrue);
      expect(p.unlockOn, isTrue);
    });

    test('the master switch gates both slots', () {
      final p = AdsPolicy.parse({..._full(), 'enabled': false});
      expect(p.waitingOn, isFalse);
      expect(p.unlockOn, isFalse);
    });

    test('bounds and unit-id format fall back per field', () {
      for (final bad in [0, 51, -1, 2.5, '5']) {
        final p = AdsPolicy.parse({
          ..._full(),
          'unlock': {
            'enabled': true,
            'freeCount': bad,
            'batchSize': bad,
            'admobFallback': true,
          },
        });
        expect(p.unlock.freeCount, 5, reason: '$bad');
        expect(p.unlock.batchSize, 5, reason: '$bad');
        expect(p.unlock.enabled, isTrue);
        expect(p.unlock.admobFallback, isTrue);
      }
      final edges = AdsPolicy.parse({
        'unlock': {'freeCount': 1, 'batchSize': 50},
      });
      expect(edges.unlock.freeCount, 1);
      expect(edges.unlock.batchSize, 50);
      expect(edges.unlock.enabled, isFalse);

      final ids = AdsPolicy.parse({
        ..._full(),
        'admob': {
          'androidBannerUnitId': 'ca-app-pub-123/456',
          'iosBannerUnitId': 'ca-app-pub-3940256099942544~1458002511',
          'androidRewardedUnitId': 42,
          'iosRewardedUnitId': ' $_rewarded',
        },
      });
      expect(ids.admob.androidBannerUnitId, isNull);
      expect(ids.admob.iosBannerUnitId, isNull);
      expect(ids.admob.androidRewardedUnitId, isNull);
      expect(ids.admob.iosRewardedUnitId, isNull);
      expect(ids.enabled, isTrue);

      final mistyped = AdsPolicy.parse({
        'enabled': 'yes',
        'waiting': 'on',
        'unlock': [1],
        'admob': null,
      });
      expect(mistyped, AdsPolicy.off);
    });
  });

  test('unit ids per platform', () {
    final p = AdsPolicy.parse(_full());
    expect(p.admob.bannerFor(TargetPlatform.android), _unit);
    expect(p.admob.rewardedFor(TargetPlatform.android), _rewarded);
    expect(p.admob.rewardedFor(TargetPlatform.iOS), isNull);
    expect(p.admob.bannerFor(TargetPlatform.macOS), isNull);
  });

  test('adsPolicyProvider reads AppConfig.current (off in tests)', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(adsPolicyProvider), AdsPolicy.off);
  });
}
