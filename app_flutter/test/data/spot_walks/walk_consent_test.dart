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

import '../../support/fake_consent_repository.dart';

void main() {
  late SharedPreferences prefs;
  late FakeConsentRepository server;
  late DateTime now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    server = FakeConsentRepository();
    now = DateTime.utc(2026, 12, 27, 3);
  });

  ProviderContainer container({bool enabled = true, String? uid = 'a'}) =>
      ProviderContainer.test(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => now),
          consentRepositoryProvider.overrideWithValue(server),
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
    server.offline = true;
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

  group('sync', () {
    WalkConsentController of(ProviderContainer c, [String uid = 'a']) =>
        c.read(walkConsentProvider(uid).notifier);

    test('each answer is sent once and marked', () async {
      final c = container();
      await of(c).set(true);
      expect(await of(c).sync(), isTrue);
      expect(stored('a')['synced'], isTrue);
      now = now.add(const Duration(minutes: 1));
      await of(c).set(false);
      expect(await of(c).sync(), isTrue);
      expect(await of(c).sync(), isTrue);
      expect(server.puts, [
        (
          granted: true,
          version: walkConsentVersion,
          decidedAt: DateTime.utc(2026, 12, 27, 3),
        ),
        (
          granted: false,
          version: walkConsentVersion,
          decidedAt: DateTime.utc(2026, 12, 27, 3, 1),
        ),
      ]);
    });

    test('offline: works on the phone, and the next launch sends only the '
        'latest', () async {
      server.offline = true;
      final c = container();
      await of(c).set(true);
      expect(await of(c).sync(), isFalse);
      expect(c.read(walkConsentProvider('a')), WalkConsent.granted);
      expect(stored('a')['synced'], isFalse);
      now = now.add(const Duration(minutes: 1));
      await of(c).set(false);
      expect(await of(c).sync(), isFalse);

      server.offline = false;
      expect(await of(container()).sync(), isTrue);
      expect(server.puts.single.granted, isFalse);
      expect(server.puts.single.decidedAt, DateTime.utc(2026, 12, 27, 3, 1));
      expect(stored('a')['synced'], isTrue);
    });

    test('an answer changed on its way is followed by the new one', () async {
      final c = container();
      server.during = () async {
        server.during = null;
        now = now.add(const Duration(minutes: 1));
        await of(c).set(false);
      };
      await of(c).set(true);
      expect(await of(c).sync(), isTrue);
      expect(server.puts.map((p) => p.granted), [true, false]);
      expect(stored('a'), containsPair('granted', false));
      expect(stored('a'), containsPair('synced', true));
    });

    test('nothing to send without an answer', () async {
      expect(await of(container()).sync(), isTrue);
      expect(server.attempts, 0);
    });

    test('never sent with the token of another account', () async {
      server.offline = true;
      final c = container();
      await of(c).set(true);
      expect(await of(c).sync(), isFalse);
      server.offline = false;
      for (final uid in ['b', null]) {
        expect(await of(container(uid: uid)).sync(), isFalse);
      }
      expect(server.puts, isEmpty);
    });

    test('a withdrawal given to an older text still goes', () async {
      await prefs.setString(
        walkConsentKey('a'),
        jsonEncode({
          'version': '2026-01-01',
          'granted': false,
          'at': '2026-02-01T00:00:00.000Z',
          'synced': false,
        }),
      );
      final c = container();
      expect(c.read(walkConsentProvider('a')), WalkConsent.unknown);
      expect(await of(c).sync(), isTrue);
      expect(server.puts.single.version, '2026-01-01');
      expect(c.read(walkConsentProvider('a')), WalkConsent.unknown);
    });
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
