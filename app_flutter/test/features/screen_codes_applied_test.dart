// test/features/screen_codes_applied_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/content/fake_content_repositories.dart';
import 'package:photobooking/data/photographer/availability_providers.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/data/photographer/photographer_intro.dart';
import 'package:photobooking/data/photographer/photographer_setup_providers.dart';
import 'package:photobooking/data/photographer/service_package.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_repository.dart';
import 'package:photobooking/features/auth/login_screen.dart';
import 'package:photobooking/features/auth/register_screen.dart';
import 'package:photobooking/features/calendar/my_calendar_screen.dart';
import 'package:photobooking/features/onboarding/role_screen.dart';
import 'package:photobooking/features/onboarding/session_error_screen.dart';
import 'package:photobooking/features/onboarding/splash_screen.dart';
import 'package:photobooking/features/photographer_setup/setup_intro_screen.dart';
import 'package:photobooking/features/photographer_setup/setup_packages_screen.dart';
import 'package:photobooking/features/profile/profile_tab.dart';
import 'package:photobooking/features/settings/edit_profile_screen.dart';
import 'package:photobooking/features/settings/settings_screen.dart';
import 'package:photobooking/features/settings/theme_mode_controller.dart';
import 'package:photobooking/l10n/app_localizations.dart';
import 'package:photobooking/data/studio/studio_providers.dart';
import 'package:photobooking/data/organizer/organizer_providers.dart';
import '../support/studio_world.dart' show FakeStudioRepository;
import '../support/fake_organizer_repository.dart';
import '../support/staff_app.dart';
import '../support/staff_desks.dart';
import '../support/staff_world.dart';

Future<void> _show(WidgetTester tester, Widget screen) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final auth = FakeAuthRepository();
  final users = FakeUserRepository();
  final u = await auth.registerWithEmail('a@b.vn', 'password1', 'Minh');
  await users.ensureProfile(u);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        studioRepositoryProvider.overrideWithValue(FakeStudioRepository()),
        organizerRepositoryProvider.overrideWithValue(FakeOrganizerRepository()),
        userRepositoryProvider.overrideWithValue(users),
        photographerIntroRepositoryProvider.overrideWithValue(
          FakePhotographerIntroRepository(),
        ),
        availabilityRepositoryProvider.overrideWithValue(
          FakeAvailabilityRepository(),
        ),
        servicePackageRepositoryProvider.overrideWithValue(
          FakeServicePackageRepository(),
        ),
        userContactRepositoryProvider.overrideWithValue(
          FakeUserContactRepository(),
        ),
        sharedPreferencesProvider.overrideWithValue(prefs),
        postRepositoryProvider.overrideWithValue(FakePostRepository()),
      ],
      child: ScreenCodeScope(
        visible: true,
        child: MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  const cases = <(String, Widget)>[
    (ScreenCodes.login, LoginScreen()),
    (ScreenCodes.role, RoleScreen()),
    (ScreenCodes.profile, ProfileTab()),
    (ScreenCodes.settings, SettingsScreen()),
    (ScreenCodes.register, RegisterScreen()),
    (ScreenCodes.editProfile, EditProfileScreen()),
    (ScreenCodes.splash, SplashScreen()),
    (ScreenCodes.setupProfile, SetupIntroScreen()),
    (ScreenCodes.setupProfile, SetupPackagesScreen()),
    (ScreenCodes.myCalendar, MyCalendarScreen()),
    (ScreenCodes.sessionError, SessionErrorScreen()),
  ];
  for (final (code, screen) in cases) {
    testWidgets('$code is shown on ${screen.runtimeType}', (tester) async {
      await _show(tester, screen);
      expect(find.text(code), findsOneWidget);
    });
  }

  // S23 in the app, over its real routes. S23.08 and S23.10 on are web only.
  final report = Uri.encodeComponent(StaffDesks.reportKey);
  final staffCases = <(String, String)>[
    (ScreenCodes.staffHome, ''),
    (ScreenCodes.staffDisputes, '/disputes'),
    (
      '${ScreenCodes.staffDisputes}.detail',
      '/disputes/${StaffDesks.disputeId}',
    ),
    (ScreenCodes.staffPayouts, '/payouts'),
    ('${ScreenCodes.staffPayouts}.detail', '/payouts/${StaffDesks.payoutId}'),
    (ScreenCodes.staffManualRefunds, '/refunds'),
    (
      '${ScreenCodes.staffManualRefunds}.detail',
      '/refunds/${StaffDesks.refundId}',
    ),
    (ScreenCodes.staffVerifications, '/verifications'),
    (ScreenCodes.staffReports, '/reports'),
    ('${ScreenCodes.staffReports}.detail', '/reports/$report'),
    (ScreenCodes.staffSupportInbox, '/inbox'),
    (
      '${ScreenCodes.staffSupportInbox}.chat',
      '/inbox/${StaffDesks.helpThread}',
    ),
    (ScreenCodes.staffAwardReviews, '/awards'),
  ];
  for (final (code, path) in staffCases) {
    testWidgets('$code is shown on /internal/staff$path', (tester) async {
      final w = FakeStaffWorld(role: 'admin');
      StaffDesks(w);
      await pumpStaffApp(
        tester,
        w,
        '/internal/staff$path',
        showScreenCodes: true,
      );
      expect(find.text(code), findsOneWidget);
    });
  }

  testWidgets('S23.09.locked is shown on the staff lock', (tester) async {
    await pumpStaffApp(
      tester,
      FakeStaffWorld()..stepUp = true,
      '/internal/staff',
      showScreenCodes: true,
    );
    expect(find.text('${ScreenCodes.staffHome}.locked'), findsOneWidget);
  });
}
