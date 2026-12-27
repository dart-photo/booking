// test/data/spot_walks/walk_consent_test.dart
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  ProviderContainer container({bool enabled = true, String? uid = 'a'}) =>
      ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 27, 3)),
          spotWalksEnabledProvider.overrideWithValue(enabled),
          authRepositoryProvider.overrideWithValue(
            FakeAuthRepository(
              initialUser: uid == null ? null : AuthUser(uid: uid),
            ),
          ),
        ],
      );

  Map<String, Object?> stored(String uid) =>
      jsonDecode(prefs.getString('walkConsent.$uid')!) as Map<String, Object?>;

  test('unknown until asked, then what the user said', () async {
    final c = container();
    expect(c.read(walkConsentProvider('a')), WalkConsent.unknown);
    await c.read(walkConsentProvider('a').notifier).set(true);
    expect(c.read(walkConsentProvider('a')), WalkConsent.granted);
    expect(stored('a'), {
      'version': walkConsentVersion,
      'granted': true,
      'at': '2026-12-27T03:00:00.000Z',
      'synced': false,
    });
    await c.read(walkConsentProvider('a').notifier).set(false);
    expect(c.read(walkConsentProvider('a')), WalkConsent.denied);

    // The next launch reads the same answer.
    expect(container().read(walkConsentProvider('a')), WalkConsent.denied);
  });

  test('an answer to an older text, or a broken one, is unknown', () async {
    for (final raw in [
      jsonEncode({'version': '2026-01-01', 'granted': true}),
      jsonEncode({'version': walkConsentVersion}),
      '[]',
      '{',
    ]) {
      await prefs.setString(walkConsentKey('a'), raw);
      expect(
        container().read(walkConsentProvider('a')),
        WalkConsent.unknown,
        reason: raw,
      );
    }
  });

  test('another account on the phone is asked itself', () async {
    final c = container();
    await c.read(walkConsentProvider('a').notifier).set(true);
    expect(c.read(walkConsentProvider('b')), WalkConsent.unknown);
  });

  test('collecting needs the user, the flag and the consent', () async {
    Future<bool> allowed(ProviderContainer c) async {
      c.listen(walkCollectAllowedProvider, (_, _) {});
      await c.read(authStateProvider.future);
      return c.read(walkCollectAllowedProvider);
    }

    expect(await allowed(container()), isFalse);
    await container().read(walkConsentProvider('a').notifier).set(true);
    expect(await allowed(container()), isTrue);
    expect(await allowed(container(enabled: false)), isFalse);
    expect(await allowed(container(uid: null)), isFalse);
    expect(await allowed(container(uid: 'b')), isFalse);
  });
}
