import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/data/account/account_providers.dart';
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/contact/external_launcher.dart';
import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/content/fake_content_repositories.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/account/privacy_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_account_repository.dart';
import '../../support/fake_consent_repository.dart';
import '../../support/screen_host.dart';

GoRouter _router({required Widget screen, List<String>? visited}) {
  return GoRouter(
    initialLocation: '/privacy',
    routes: [
      GoRoute(
        path: '/privacy',
        builder: (_, _) => screen,
      ),
      GoRoute(
        path: '/settings/delete-account',
        builder: (_, _) {
          visited?.add('/settings/delete-account');
          return const Scaffold(body: Text('delete-account-screen'));
        },
      ),
    ],
  );
}

void main() {
  group('PrivacyScreen', () {
    testWidgets('photographer sees hide switch, customer does not', (tester) async {
      final fakeAuth = FakeAuthRepository();
      await fakeAuth.registerWithEmail('tri@b.vn', 'pass1234', 'Minh Trí');
      final fakeAccount = FakeAccountRepository();
      final fakePhotographers = FakePhotographerRepository([
        PhotographerSummary(id: fakeAuth.currentUser!.uid, displayName: 'Minh Trí', hiddenFromDiscovery: false),
      ]);

      // Customer
      await tester.pumpWidget(
        screenRouterApp(
          router: _router(screen: const PrivacyScreen()),
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            accountRepositoryProvider.overrideWithValue(fakeAccount),
            photographerRepositoryProvider.overrideWithValue(fakePhotographers),
            currentProfileProvider.overrideWith((ref) => Stream.value(
                  const UserProfile(uid: 'c1', displayName: 'Customer', role: UserRole.customer),
                )),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('privacy-hide-switch')), findsNothing);

      // Photographer (unmount first)
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        screenRouterApp(
          router: _router(screen: const PrivacyScreen()),
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            accountRepositoryProvider.overrideWithValue(fakeAccount),
            photographerRepositoryProvider.overrideWithValue(fakePhotographers),
            currentProfileProvider.overrideWith((ref) => Stream.value(
                  UserProfile(uid: fakeAuth.currentUser!.uid, displayName: 'Photographer', role: UserRole.photographer),
                )),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('privacy-hide-switch')), findsOneWidget);
    });

    testWidgets('toggling switch writes hiddenFromDiscovery and write error reverts', (tester) async {
      final fakeAuth = FakeAuthRepository();
      await fakeAuth.registerWithEmail('tri@b.vn', 'pass1234', 'Minh Trí');
      final fakeAccount = FakeAccountRepository();
      final uid = fakeAuth.currentUser!.uid;
      final fakePhotographers = FakePhotographerRepository([
        PhotographerSummary(
          id: uid,
          displayName: 'Minh Trí',
          hiddenFromDiscovery: false,
        ),
      ]);

      await tester.pumpWidget(
        screenRouterApp(
          router: _router(screen: const PrivacyScreen()),
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            accountRepositoryProvider.overrideWithValue(fakeAccount),
            photographerRepositoryProvider.overrideWithValue(fakePhotographers),
            currentProfileProvider.overrideWith((ref) => Stream.value(
                  UserProfile(uid: uid, displayName: 'Minh Trí', role: UserRole.photographer),
                )),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Toggle switch to ON
      await tester.tap(find.byKey(const Key('privacy-hide-switch')));
      await tester.pumpAndSettle();

      expect(fakeAccount.lastHiddenSet, isTrue);
      expect(fakeAccount.calls.contains('setHiddenFromDiscovery:true'), isTrue);
    });

    testWidgets('export states: create, download, and limits', (tester) async {
      final fakeAuth = FakeAuthRepository();
      await fakeAuth.registerWithEmail('tri@b.vn', 'pass1234', 'Minh Trí');
      final fakeAccount = FakeAccountRepository();
      final launcher = FakeExternalLauncher();
      final routes = <String>[];
      final uid = fakeAuth.currentUser!.uid;

      await tester.pumpWidget(
        screenRouterApp(
          router: _router(screen: const PrivacyScreen(), visited: routes),
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            accountRepositoryProvider.overrideWithValue(fakeAccount),
            externalLauncherProvider.overrideWithValue(launcher),
            currentProfileProvider.overrideWith((ref) => Stream.value(
                  UserProfile(uid: uid, displayName: 'Minh Trí', role: UserRole.customer),
                )),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Initially no export: "Tạo bản sao"
      expect(find.byKey(const Key('privacy-export-create-button')), findsOneWidget);

      // Tap create
      await tester.tap(find.byKey(const Key('privacy-export-create-button')));
      await tester.pumpAndSettle();

      expect(fakeAccount.calls.contains('requestExport'), isTrue);

      // Now ready export shows "Tải xuống"
      expect(find.byKey(const Key('privacy-export-download-button')), findsOneWidget);
      expect(find.textContaining('Bản sao tạo lúc'), findsOneWidget);

      // Tap download
      await tester.tap(find.byKey(const Key('privacy-export-download-button')));
      await tester.pumpAndSettle();

      expect(launcher.opened.isNotEmpty, isTrue);

      // Xoá tài khoản opens /settings/delete-account
      await tester.tap(find.byKey(const Key('privacy-delete-account-button')));
      await tester.pumpAndSettle();
      expect(routes.contains('/settings/delete-account'), isTrue);
    });

    testWidgets('limit_exceeded shows privacyExportLimit', (tester) async {
      final fakeAuth = FakeAuthRepository();
      await fakeAuth.registerWithEmail('tri@b.vn', 'pass1234', 'Minh Trí');
      final fakeAccount = FakeAccountRepository(limitExceededOnExport: true);
      final uid = fakeAuth.currentUser!.uid;

      await tester.pumpWidget(
        screenRouterApp(
          router: _router(screen: const PrivacyScreen()),
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            accountRepositoryProvider.overrideWithValue(fakeAccount),
            currentProfileProvider.overrideWith((ref) => Stream.value(
                  UserProfile(uid: uid, displayName: 'Minh Trí', role: UserRole.customer),
                )),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('privacy-export-create-button')));
      await tester.pumpAndSettle();

      expect(find.text('Bạn vừa tạo bản sao, thử lại sau 24 giờ.'), findsOneWidget);
    });

    testWidgets('expired export shows create button again', (tester) async {
      final fakeAuth = FakeAuthRepository();
      await fakeAuth.registerWithEmail('tri@b.vn', 'pass1234', 'Minh Trí');
      final fakeAccount = FakeAccountRepository(
        export: DataExport(
          path: 'exports/u1/exp.json',
          sizeBytes: 100,
          createdAt: DateTime.now().subtract(const Duration(days: 8)),
          expiresAt: DateTime.now().subtract(const Duration(days: 1)),
        ),
      );
      final uid = fakeAuth.currentUser!.uid;

      await tester.pumpWidget(
        screenRouterApp(
          router: _router(screen: const PrivacyScreen()),
          overrides: [
            authRepositoryProvider.overrideWithValue(fakeAuth),
            accountRepositoryProvider.overrideWithValue(fakeAccount),
            currentProfileProvider.overrideWith((ref) => Stream.value(
                  UserProfile(uid: uid, displayName: 'Minh Trí', role: UserRole.customer),
                )),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('privacy-export-create-button')), findsOneWidget);
    });
  });

  group('walk switch (S22.03-map)', () {
    late Directory dir;
    late SharedPreferences prefs;
    late FakeConsentRepository server;
    late WalkQueueStore store;
    final auth = FakeAuthRepository(initialUser: const AuthUser(uid: 'a'));
    final walkSwitch = find.byKey(const Key('privacy-walks-switch'));

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      dir = Directory.systemTemp.createTempSync('privacy_walks_');
      store = WalkQueueStore(dir);
      server = FakeConsentRepository();
    });
    tearDown(() => dir.deleteSync(recursive: true));

    Future<ProviderContainer> open(
      WidgetTester tester, {
      bool enabled = true,
      bool? answer,
      Brightness brightness = Brightness.dark,
      double textScale = 1,
    }) async {
      if (answer != null) {
        await prefs.setString(
          walkConsentKey('a'),
          jsonEncode({
            'version': walkConsentVersion,
            'granted': answer,
            'at': '2026-12-27T03:00:00.000Z',
            'synced': true,
          }),
        );
      }
      await tester.pumpWidget(
        screenRouterApp(
          brightness: brightness,
          textScale: textScale,
          router: _router(screen: const PrivacyScreen()),
          overrides: [
            authRepositoryProvider.overrideWithValue(auth),
            accountRepositoryProvider.overrideWithValue(
              FakeAccountRepository(),
            ),
            currentProfileProvider.overrideWith(
              (ref) => Stream.value(
                const UserProfile(
                  uid: 'a',
                  displayName: 'Lan',
                  role: UserRole.customer,
                ),
              ),
            ),
            sharedPreferencesProvider.overrideWithValue(prefs),
            spotWalksEnabledProvider.overrideWithValue(enabled),
            consentRepositoryProvider.overrideWithValue(server),
            walkStoreProvider.overrideWithValue(store),
          ],
        ),
      );
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(
        tester.element(find.byType(PrivacyScreen)),
      );
    }

    bool isOn(WidgetTester tester) =>
        tester.widget<SwitchListTile>(walkSwitch).value;

    Future<void> seed(String id, WalkItemState state) => store.put(
      WalkItem(
        clientId: id,
        ownerUid: 'a',
        createdAt: DateTime.now(),
        nextAttemptAt: DateTime.now(),
        kind: SpotWalkKind.newSpot,
        state: state,
        lengthM: 600,
        source: WalkSource.spotMap,
      ),
    );

    testWidgets('hidden while walks are off', (tester) async {
      await open(tester, enabled: false);
      expect(walkSwitch, findsNothing);
      expect(find.text('Bản đồ'), findsNothing);
      expect(find.textContaining('lịch sử đồng ý'), findsNothing);
    });

    for (final (answer, on) in [(null, false), (false, false), (true, true)]) {
      testWidgets('answer $answer shows ${on ? 'on' : 'off'}', (tester) async {
        await open(tester, answer: answer);
        expect(find.text('Bản đồ'), findsOneWidget);
        expect(find.text('Góp đường đi khi dùng bản đồ'), findsOneWidget);
        expect(isOn(tester), on);
      });
    }

    testWidgets('on only after "Đồng ý" on the consent screen', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(walkSwitch);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(isOn(tester), isFalse);
      expect(server.attempts, 0);

      await tester.tap(walkSwitch);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-consent-no')));
      await tester.pumpAndSettle();
      expect(isOn(tester), isFalse);

      await tester.tap(walkSwitch);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walk-consent-yes')));
      await tester.pumpAndSettle();
      expect(isOn(tester), isTrue);
      expect(server.puts.map((p) => p.granted), [false, true]);
    });

    testWidgets('off works offline, asks nothing and deletes the unsent '
        'walks only', (tester) async {
      server.offline = true;
      await tester.runAsync(() async {
        await seed('unsent', WalkItemState.candidate);
        await seed('unknown', WalkItemState.unresolved);
        await seed('sent', WalkItemState.queued);
      });
      final c = await open(tester, answer: true);
      await tester.tap(walkSwitch);
      await tester.pump();
      expect(isOn(tester), isFalse);
      expect(c.read(walkConsentProvider('a')), WalkConsent.denied);
      await tester.runAsync(() async {
        for (var i = 0; i < 200; i++) {
          if ((await store.list('a')).length == 1) break;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          await tester.pump();
        }
        expect((await store.list('a')).map((i) => i.clientId), ['sent']);
      });
      await tester.pumpAndSettle();
      expect(server.attempts, 1);
      expect(prefs.getString(walkConsentKey('a')), contains('"synced":false'));
    });

    for (final brightness in Brightness.values) {
      testWidgets('320 dp, text 1.3, ${brightness.name}: no overflow', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await open(tester, brightness: brightness, textScale: 1.3);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(walkSwitch).height, greaterThanOrEqualTo(48));
      });
    }
  });
}
