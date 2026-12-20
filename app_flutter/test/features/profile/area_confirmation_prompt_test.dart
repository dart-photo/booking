// test/features/profile/area_confirmation_prompt_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/award/award_providers.dart';
import 'package:photobooking/data/award/award_repository.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/photographer/photographer_intro.dart';
import 'package:photobooking/data/photographer/photographer_setup_providers.dart';
import 'package:photobooking/data/photographer/public_profile.dart';
import 'package:photobooking/data/photographer/public_profile_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/push/notification_permission.dart';
import 'package:photobooking/data/push/push_providers.dart';
import 'package:photobooking/data/skills/skills_providers.dart';
import 'package:photobooking/data/skills/skills_repository.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/user/user_repository.dart';
import 'package:photobooking/data/verification/verification_providers.dart';
import 'package:photobooking/data/verification/verification_repository.dart';
import 'package:photobooking/features/settings/settings_screen.dart';
import 'package:photobooking/l10n/app_localizations.dart';
import 'package:photobooking/data/studio/studio_providers.dart';
import 'package:photobooking/data/organizer/organizer_providers.dart';

import '../../support/content_fixtures.dart';
import '../../support/fake_push.dart';
import '../../support/photo_scope.dart';
import '../../support/studio_world.dart' show FakeStudioRepository;
import '../../support/fake_organizer_repository.dart';

/// A profile repository whose flag clears once the stub setup screen "saves"
/// an area code, as the server does.
class _FlagRepo extends FakePublicProfileRepository {
  _FlagRepo(this.uid, {required this.flagged});
  final String uid;
  bool flagged;

  @override
  Future<PhotographerProfile?> load(String uid) async => PhotographerProfile(
    summary: fixturePhotographer(uid, providerType: ProviderType.individual),
    serviceAreaCode: flagged ? null : 'can-tho',
    needsAreaConfirmation: flagged,
  );
}

Future<_FlagRepo> _open(WidgetTester tester, {required bool flagged}) async {
  tester.view.physicalSize = const Size(390, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final auth = FakeAuthRepository();
  final users = FakeUserRepository();
  final u = await auth.registerWithEmail('a@b.vn', 'password1', 'Minh');
  await users.ensureProfile(u);
  await users.setRole(u.uid, UserRole.photographer);
  final repo = _FlagRepo(u.uid, flagged: flagged);
  final intros = FakePhotographerIntroRepository()
    ..seed(
      u.uid,
      const PhotographerIntro(providerType: ProviderType.individual),
    );

  Widget stub(BuildContext _, GoRouterState s) =>
      Scaffold(body: Text('stub ${s.uri}'));
  final router = GoRouter(
    initialLocation: '/settings',
    routes: [
      GoRoute(path: '/settings', builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: '/setup/4',
        builder: (context, _) => Scaffold(
          body: TextButton(
            key: const Key('save-area'),
            onPressed: () {
              repo.flagged = false;
              context.pop();
            },
            child: const Text('save'),
          ),
        ),
      ),
      for (final p in [
        '/verify/start',
        '/verify/business',
        '/me/awards',
        '/u/:uid',
        '/profile/phone',
        '/profile/skills',
      ])
        GoRoute(path: p, builder: stub),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        studioRepositoryProvider.overrideWithValue(FakeStudioRepository()),
        organizerRepositoryProvider.overrideWithValue(
          FakeOrganizerRepository(),
        ),
        userRepositoryProvider.overrideWithValue(users),
        userContactRepositoryProvider.overrideWithValue(
          FakeUserContactRepository(),
        ),
        sharedPreferencesProvider.overrideWithValue(prefs),
        skillsRepositoryProvider.overrideWithValue(FakeSkillsRepository()),
        pushMessagingProvider.overrideWithValue(FakePushMessaging()),
        notificationPermissionProvider.overrideWithValue(
          FakeNotificationPermission(NotificationPermissionStatus.denied),
        ),
        deviceRegistryProvider.overrideWithValue(FakeDeviceRegistry()),
        publicProfileRepositoryProvider.overrideWithValue(repo),
        awardRepositoryProvider.overrideWithValue(
          FakeAwardRepository(uid: u.uid)..setTier(null),
        ),
        photographerIntroRepositoryProvider.overrideWithValue(intros),
        verificationRepositoryProvider.overrideWithValue(
          FakeVerificationRepository(uid: u.uid),
        ),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => testPhotoScope(child: child!),
        locale: const Locale('vi'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

final _banner = find.text('Chọn lại khu vực hoạt động của bạn');

void main() {
  testWidgets('flagged profile shows one banner that opens the area field and '
      'goes away once a code is saved', (tester) async {
    await _open(tester, flagged: true);
    expect(_banner, findsOneWidget);

    await tester.tap(_banner);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-area')));
    await tester.pumpAndSettle();

    expect(_banner, findsNothing);
  });

  testWidgets('a profile with an area code shows no banner', (tester) async {
    await _open(tester, flagged: false);
    expect(_banner, findsNothing);
  });
}
