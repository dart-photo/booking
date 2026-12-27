import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/award/award_providers.dart';
import 'package:photobooking/data/award/award_repository.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/violations/violation.dart';
import 'package:photobooking/data/violations/violations_providers.dart';
import 'package:photobooking/data/violations/violations_repository.dart';
import 'package:photobooking/data/media/upload_rejected.dart';
import 'package:photobooking/data/photographer/public_profile.dart';
import 'package:photobooking/data/photographer/public_profile_providers.dart';
import 'package:photobooking/data/push/notification_permission.dart';
import 'package:photobooking/data/push/push_providers.dart';
import 'package:photobooking/data/skills/photographer_skills.dart';
import 'package:photobooking/data/skills/skills_providers.dart';
import 'package:photobooking/data/skills/skills_repository.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/user/user_repository.dart';
import 'package:photobooking/features/settings/button_style_controller.dart';
import 'package:photobooking/features/settings/edit_profile_screen.dart';
import 'package:photobooking/features/settings/settings_links.dart';
import 'package:photobooking/features/settings/settings_screen.dart';
import 'package:photobooking/features/settings/show_screen_codes_controller.dart';
import 'package:photobooking/features/settings/theme_mode_controller.dart';
import 'package:photobooking/l10n/app_localizations.dart';
import 'package:photobooking/data/studio/studio_providers.dart';
import 'package:photobooking/data/organizer/organizer_providers.dart';

import '../../support/content_fixtures.dart';
import '../../support/fake_push.dart';
import '../../support/idle.dart';
import '../../support/photo_scope.dart';
import '../../support/studio_world.dart' show FakeStudioRepository;
import '../../support/fake_organizer_repository.dart';

Future<Widget> _app({
  required FakeAuthRepository auth,
  required FakeUserRepository users,
  required SharedPreferences prefs,
  FakeUserContactRepository? contacts,
  FakeImagePicker? picker,
  FakeMediaUploader? uploader,
  FakeSkillsRepository? skills,
  FakeDeviceRegistry? devices,
  FakePublicProfileRepository? profiles,
  FakeViolationsRepository? violations,
  bool flags = false,
  bool unsentWalks = false,
}) async {
  Widget stub(BuildContext _, GoRouterState s) =>
      Scaffold(body: Text('stub ${s.uri}'));
  final router = GoRouter(
    initialLocation: '/settings',
    routes: [
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'profile',
            builder: (_, _) => const EditProfileScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (_, _) => const Text('notification settings'),
          ),
          GoRoute(
            path: 'privacy',
            builder: (_, _) => const Text('privacy settings'),
          ),
        ],
      ),
      GoRoute(
        path: '/profile/phone',
        builder: (_, s) => Text('phone ${s.uri}'),
      ),
      GoRoute(path: '/profile/skills', builder: (_, _) => const Text('skills')),
      GoRoute(path: '/events/mine', builder: (_, _) => const Text('my events')),
      GoRoute(
        path: '/u/:uid',
        builder: (_, s) => Text('public ${s.pathParameters['uid']}'),
      ),
      GoRoute(path: '/setup/4', builder: stub),
      GoRoute(path: '/me/awards', builder: stub),
      GoRoute(path: '/verify/start', builder: stub),
      GoRoute(path: '/me/studio', builder: stub),
      GoRoute(path: '/studio/members', builder: stub),
      GoRoute(path: '/me/payments', builder: stub),
      GoRoute(path: '/scan', builder: stub),
    ],
  );
  return ProviderScope(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      studioRepositoryProvider.overrideWithValue(FakeStudioRepository()),
      organizerRepositoryProvider.overrideWithValue(FakeOrganizerRepository()),
      userRepositoryProvider.overrideWithValue(users),
      userContactRepositoryProvider.overrideWithValue(
        contacts ?? FakeUserContactRepository(),
      ),
      violationsRepositoryProvider.overrideWithValue(
        violations ?? FakeViolationsRepository(),
      ),
      sharedPreferencesProvider.overrideWithValue(prefs),
      hasUnsentWalksProvider.overrideWith((_, _) => unsentWalks),
      imagePickerProvider.overrideWithValue(picker ?? FakeImagePicker()),
      mediaUploaderProvider.overrideWithValue(uploader ?? FakeMediaUploader()),
      skillsRepositoryProvider.overrideWithValue(
        skills ?? FakeSkillsRepository(),
      ),
      // Push ports: no plugin runs in tests.
      pushMessagingProvider.overrideWithValue(FakePushMessaging()),
      notificationPermissionProvider.overrideWithValue(
        FakeNotificationPermission(NotificationPermissionStatus.denied),
      ),
      deviceRegistryProvider.overrideWithValue(devices ?? FakeDeviceRegistry()),
      if (profiles != null) ...[
        publicProfileRepositoryProvider.overrideWithValue(profiles),
        // No live tier: the type comes from the profile above.
        awardRepositoryProvider.overrideWithValue(
          FakeAwardRepository(uid: auth.currentUser!.uid)..setTier(null),
        ),
      ],
      if (flags) ...[
        verifyStartReadyProvider.overrideWithValue(true),
        studioRoutesReadyProvider.overrideWithValue(true),
      ],
    ],
    child: MaterialApp.router(
      routerConfig: router,
      builder: (context, child) => testPhotoScope(child: child!),
      locale: const Locale('vi'),
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
}

Future<(FakeAuthRepository, FakeUserRepository)> _signedIn([
  UserRole? role,
]) async {
  final auth = FakeAuthRepository();
  final users = FakeUserRepository();
  final u = await auth.registerWithEmail('a@b.vn', 'password1', 'Minh');
  await users.ensureProfile(u);
  if (role != null) await users.setRole(u.uid, role);
  return (auth, users);
}

void main() {
  test(
    'button style defaults to gradient and restores the saved choice',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c.dispose);
      expect(c.read(buttonStyleProvider), ButtonStyleMode.gradient);
      await c.read(buttonStyleProvider.notifier).set(ButtonStyleMode.avatar);
      expect(prefs.getString('buttonStyle'), 'avatar');
      final again = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(again.dispose);
      expect(again.read(buttonStyleProvider), ButtonStyleMode.avatar);
    },
  );

  test('theme mode defaults to dark and restores the saved choice', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final c = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(c.dispose);
    expect(c.read(themeModeProvider), ThemeMode.dark);
    await c.read(themeModeProvider.notifier).set(ThemeMode.light);
    expect(prefs.getString('themeMode'), 'light');

    final again = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(again.dispose);
    expect(again.read(themeModeProvider), ThemeMode.light);
  });

  testWidgets('appearance is a SegmentedTabs Tối / Sáng / Theo hệ thống and '
      'applies at once', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    await tester.pumpWidget(await _app(auth: auth, users: users, prefs: prefs));
    await tester.pumpAndSettle();
    final tabs = find.byKey(const Key('settings-theme'));
    SegmentedTabs<ThemeMode> theme() =>
        tester.widget<SegmentedTabs<ThemeMode>>(tabs);
    expect(theme().value, ThemeMode.dark);
    expect(theme().options.map((o) => o.label), [
      'Tối',
      'Sáng',
      'Theo hệ thống',
    ]);
    expect(find.byKey(const Key('theme-dark')), findsNothing);

    await tester.ensureVisible(tabs);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: tabs, matching: find.text('Theo hệ thống')),
    );
    await tester.pumpAndSettle();
    expect(theme().value, ThemeMode.system);
    expect(prefs.getString('themeMode'), 'system');
    final container = ProviderScope.containerOf(tester.element(tabs));
    expect(container.read(themeModeProvider), ThemeMode.system);
  });

  testWidgets('button style is a SegmentedTabs; avatar is disabled with the '
      'hint until there is an avatar', (tester) async {
    // A saved avatar choice without a photo still shows (and paints) gradient.
    SharedPreferences.setMockInitialValues({'buttonStyle': 'avatar'});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    await tester.pumpWidget(await _app(auth: auth, users: users, prefs: prefs));
    await tester.pumpAndSettle();
    final tabs = find.byKey(const Key('settings-button-style'));
    await tester.scrollUntilVisible(tabs, 200);
    SegmentedTabs<ButtonStyleMode> style() =>
        tester.widget<SegmentedTabs<ButtonStyleMode>>(tabs);
    expect(style().options.map((o) => o.label), [
      'Gradient',
      'Ảnh đại diện làm mờ',
    ]);
    expect(style().value, ButtonStyleMode.gradient);
    expect(style().options.last.enabled, isFalse);
    expect(
      find.text('Thêm ảnh đại diện trong hồ sơ để dùng kiểu này.'),
      findsOneWidget,
    );

    await tester.ensureVisible(tabs);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: tabs, matching: find.text('Gradient')),
    );
    await tester.pumpAndSettle();
    expect(prefs.getString('buttonStyle'), 'gradient');
    await tester.tap(
      find.descendant(of: tabs, matching: find.text('Ảnh đại diện làm mờ')),
    );
    await tester.pumpAndSettle();
    expect(prefs.getString('buttonStyle'), 'gradient', reason: 'locked');

    await users.setAvatar(
      auth.currentUser!.uid,
      url: 'https://img.test/a.jpg',
      storagePath: 'avatars/a.jpg',
    );
    await tester.pumpAndSettle();
    expect(style().options.last.enabled, isTrue);
    expect(
      find.text('Thêm ảnh đại diện trong hồ sơ để dùng kiểu này.'),
      findsNothing,
    );
    await tester.tap(
      find.descendant(of: tabs, matching: find.text('Ảnh đại diện làm mờ')),
    );
    await tester.pumpAndSettle();
    expect(style().value, ButtonStyleMode.avatar);
    expect(prefs.getString('buttonStyle'), 'avatar');
  });

  testWidgets('editing the display name saves it and returns to settings', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    await tester.pumpWidget(await _app(auth: auth, users: users, prefs: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Minh'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('edit-name')), '  Minh Thư ');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();

    final uid = auth.currentUser!.uid;
    expect((await users.watch(uid).first)?.displayName, 'Minh Thư');
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Minh Thư'), findsOneWidget);
    expect(find.text('Đã lưu hồ sơ.'), findsOneWidget);
  });

  testWidgets('an empty name is rejected before saving', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    await tester.pumpWidget(await _app(auth: auth, users: users, prefs: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit-name')), '   ');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập tên hiển thị.'), findsOneWidget);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(
      (await users.watch(auth.currentUser!.uid).first)?.displayName,
      'Minh',
    );
  });

  test(
    'screen codes are on by default in debug and the choice is remembered',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(c.dispose);
      // Tests run in debug mode, where the tags are shown by default.
      expect(c.read(showScreenCodesProvider), isTrue);
      await c.read(showScreenCodesProvider.notifier).set(false);
      expect(prefs.getBool('showScreenCodes'), isFalse);

      final again = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(again.dispose);
      expect(again.read(showScreenCodesProvider), isFalse);
    },
  );

  testWidgets('the screen-code switch is offered in debug and saves', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    await tester.pumpWidget(await _app(auth: auth, users: users, prefs: prefs));
    await tester.pumpAndSettle();
    final row = find.byKey(const Key('show-screen-codes'));
    await tester.scrollUntilVisible(row, 200);
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(row).value, isTrue);

    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(row).value, isFalse);
    expect(prefs.getBool('showScreenCodes'), isFalse);
  });

  testWidgets('settings with the screen-code switch on stays idle', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'showScreenCodes': true});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    await tester.pumpWidget(await _app(auth: auth, users: users, prefs: prefs));
    await expectIdle(tester);
  });

  testWidgets('editing the phone saves it to the private contact only', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    final contacts = FakeUserContactRepository();
    await tester.pumpWidget(
      await _app(auth: auth, users: users, prefs: prefs, contacts: contacts),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('edit-phone')), '0903123456');
    await tester.pump();
    await tester.tap(find.byKey(const Key('edit-allow-whatsapp')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();

    final uid = auth.currentUser!.uid;
    expect(
      contacts.stored(uid),
      const UserContact(
        phone: '+84903123456',
        allowZalo: true,
        allowWhatsApp: true,
      ),
    );
    expect(
      (await users.watch(uid).first)!.toJson().containsKey('phone'),
      isFalse,
    );
  });

  testWidgets('without a stored number the switches wait for a valid one', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    final contacts = FakeUserContactRepository();
    await tester.pumpWidget(
      await _app(auth: auth, users: users, prefs: prefs, contacts: contacts),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();

    SwitchListTile tile(String key) =>
        tester.widget<SwitchListTile>(find.byKey(Key(key)));
    expect(tile('edit-allow-zalo').onChanged, isNull);
    expect(tile('edit-allow-whatsapp').onChanged, isNull);

    await tester.enterText(find.byKey(const Key('edit-phone')), '0903123456');
    await tester.pump();
    expect(tile('edit-allow-zalo').onChanged, isNotNull);
    expect(tile('edit-allow-whatsapp').onChanged, isNotNull);

    await tester.tap(find.byKey(const Key('edit-allow-whatsapp')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();
    expect(contacts.stored(auth.currentUser!.uid)!.allowWhatsApp, isTrue);
  });

  testWidgets('an invalid phone blocks saving', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    final contacts = FakeUserContactRepository();
    await tester.pumpWidget(
      await _app(auth: auth, users: users, prefs: prefs, contacts: contacts),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('edit-phone')), '90312345');
    await tester.tap(find.byKey(const Key('edit-save')));
    await tester.pumpAndSettle();
    expect(
      find.text('Số điện thoại chưa đúng. Ví dụ: 903 123 456'),
      findsOneWidget,
    );
    expect(contacts.stored(auth.currentUser!.uid), isNull);
    expect(
      find.byType(SettingsScreen),
      findsNothing,
    ); // still on the edit screen
  });

  testWidgets(
    'a stored number prefills the field and an empty field keeps it',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final (auth, users) = await _signedIn();
      final contacts = FakeUserContactRepository()
        ..seed(
          auth.currentUser!.uid,
          const UserContact(phone: '+84903123456', allowZalo: false),
        );
      await tester.pumpWidget(
        await _app(auth: auth, users: users, prefs: prefs, contacts: contacts),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('settings-edit-profile')));
      await tester.pumpAndSettle();
      // The hint text is also '903 123 456', so read the field's own text.
      expect(
        tester
            .widget<EditableText>(
              find.descendant(
                of: find.byKey(const Key('edit-phone')),
                matching: find.byType(EditableText),
              ),
            )
            .controller
            .text,
        '903 123 456',
      );
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const Key('edit-allow-zalo')))
            .value,
        isFalse,
      );

      await tester.enterText(find.byKey(const Key('edit-phone')), '');
      await tester.tap(find.byKey(const Key('edit-save')));
      await tester.pumpAndSettle();
      expect(contacts.stored(auth.currentUser!.uid)!.phone, '+84903123456');
    },
  );

  testWidgets('S09.03 listens to the private contact only while open', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    final contacts = FakeUserContactRepository();
    await tester.pumpWidget(
      await _app(auth: auth, users: users, prefs: prefs, contacts: contacts),
    );
    await tester.pumpAndSettle();
    // S09.02's phone row already holds the (autoDispose) contact stream; S09.03
    // shares that one subscription instead of opening a second.
    expect(contacts.watchers, 1);

    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();
    expect(contacts.watchers, 1);
    await expectIdle(tester);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(contacts.watchers, 1);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(contacts.watchers, 0);
  });

  group('mock layout', () {
    Future<void> openSettings(WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final (auth, users) = await _signedIn();
      await tester.pumpWidget(
        await _app(auth: auth, users: users, prefs: prefs),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('S09.03: own phone hint, fields on the page, sticky "Lưu"', (
      tester,
    ) async {
      await openSettings(tester);
      await tester.tap(find.byKey(const Key('settings-edit-profile')));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Số điện thoại chỉ hiện với nhiếp ảnh gia sau khi bạn thanh toán.',
        ),
        findsOneWidget,
      );
      expect(find.byType(GlassCard), findsNothing);
      expect(
        find.ancestor(
          of: find.byKey(const Key('edit-save')),
          matching: find.byType(Scrollable),
        ),
        findsNothing,
      );
      expect(
        find.ancestor(
          of: find.byKey(const Key('edit-save')),
          matching: find.byType(AppFooterBar),
        ),
        findsOneWidget,
      );
    });

    testWidgets('S09.02: small-caps muted group labels', (tester) async {
      await openSettings(tester);
      final label = tester.widget<Text>(find.text('TÀI KHOẢN'));
      expect(label.style?.fontSize, AppText.xs2);
      expect(label.style?.letterSpacing, closeTo(0.88, 0.01));
      final dark =
          Theme.of(tester.element(find.text('TÀI KHOẢN'))).brightness ==
          Brightness.dark;
      expect(
        label.style?.color,
        dark ? AppColorsDark.foregroundMuted : AppColors.foregroundMuted,
      );
      expect(
        tester.getSemantics(find.text('TÀI KHOẢN')),
        matchesSemantics(label: 'Tài khoản', isHeader: true),
      );
    });

    testWidgets('S09.02: hairlines between rows, small preview button', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await openSettings(tester);
      // Account: 3 rows (edit profile, phone, blocked users). Theme and button style are
      // segmented tabs, Thông báo a single row; Thanh toán và dữ liệu: 2 rows.
      expect(find.byType(Divider), findsNWidgets(3));
      final preview = tester.widget<AppButton>(
        find.widgetWithText(AppButton, 'Xem trước nút'),
      );
      expect(preview.size, AppButtonSize.small);
    });
  });

  testWidgets('S09.03 name field has no icon', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    await tester.pumpWidget(await _app(auth: auth, users: users, prefs: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const Key('edit-name')),
        matching: find.byIcon(AppIcons.profile),
      ),
      findsNothing,
    );
  });

  Future<void> openEdit(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    await tester.pumpWidget(await _app(auth: auth, users: users, prefs: prefs));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();
  }

  testWidgets('S09.03 keyboard up at 320x568: name field and Lưu reachable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 260);
    addTearDown(tester.view.reset);
    await openEdit(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('edit-save')).hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('edit-name')));
    expect(find.byKey(const Key('edit-name')).hitTestable(), findsOneWidget);
  });

  testWidgets('S09.03 fits 320x640 at 1.3x', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await openEdit(tester);
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('edit-save')).hitTestable(), findsOneWidget);
  });

  testWidgets('S09.03 changes the avatar and shows it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    final uploader = FakeMediaUploader();
    await tester.pumpWidget(
      await _app(
        auth: auth,
        users: users,
        prefs: prefs,
        picker: FakeImagePicker([
          [const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg')],
        ]),
        uploader: uploader,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('change-avatar')));
    await tester.pumpAndSettle();
    expect(find.text('Đã đổi ảnh đại diện.'), findsOneWidget);
    expect(
      tester.widget<AppAvatar>(find.byType(AppAvatar)).url,
      'https://storage.test/${uploader.uploaded.single}',
    );
  });

  testWidgets('S09.03 a photo with contact details is refused with the message', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final (auth, users) = await _signedIn();
    final uploader = FakeMediaUploader()
      ..rejectNames['a.jpg'] = const UploadRejected.contactInfo();
    await tester.pumpWidget(
      await _app(
        auth: auth,
        users: users,
        prefs: prefs,
        picker: FakeImagePicker([
          [const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg')],
        ]),
        uploader: uploader,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings-edit-profile')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('change-avatar')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('upload-rejected-snack')), findsOneWidget);
    expect(find.textContaining('Ảnh có thông tin liên hệ'), findsOneWidget);
    expect(find.text('Xem quy định'), findsOneWidget);
    expect(uploader.uploaded, isEmpty);
  });

  group('S09.02 Vi phạm của tôi (S20.03)', () {
    Future<void> open(
      WidgetTester tester,
      FakeViolationsRepository violations,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final (auth, users) = await _signedIn();
      await tester.pumpWidget(
        await _app(
          auth: auth,
          users: users,
          prefs: prefs,
          violations: violations,
        ),
      );
      await tester.pumpAndSettle();
    }

    ContactViolation violation() => ContactViolation(
      id: 'v1',
      createdAt: DateTime.now().toUtc(),
      source: ViolationSource.image,
      kind: 'phone',
      evidence: '09•• ••• 678',
      level: 3,
      status: ViolationStatus.active,
      appealStatus: AppealStatus.none,
      appealDeadline: DateTime.now().toUtc().add(const Duration(days: 14)),
    );

    testWidgets('hidden until the user has a violation', (tester) async {
      await open(tester, FakeViolationsRepository());
      expect(find.byKey(const Key('settings-violations')), findsNothing);
    });

    testWidgets('shown with the penalty as subtitle, opens the screen', (
      tester,
    ) async {
      final until = DateTime.now().toUtc().add(const Duration(hours: 2));
      await open(
        tester,
        FakeViolationsRepository(
          MyViolations(
            items: [violation()],
            penalties: ViolationPenalties(uploadSuspendedUntil: until),
          ),
        ),
      );
      final tile = find.byKey(const Key('settings-violations'));
      await tester.ensureVisible(tile);
      expect(find.text('Vi phạm của tôi'), findsOneWidget);
      expect(find.textContaining('Khoá tải ảnh tới'), findsOneWidget);
    });
  });

  group('S09.02 account rows', () {
    Future<void> open(
      WidgetTester tester,
      FakeAuthRepository auth,
      FakeUserRepository users, {
      FakeUserContactRepository? contacts,
      FakeSkillsRepository? skills,
      FakeDeviceRegistry? devices,
      bool unsentWalks = false,
    }) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        await _app(
          auth: auth,
          users: users,
          prefs: prefs,
          contacts: contacts,
          skills: skills,
          devices: devices,
          unsentWalks: unsentWalks,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('everyone can add a phone number; customers see no more', (
      tester,
    ) async {
      final (auth, users) = await _signedIn(UserRole.customer);
      await open(tester, auth, users);
      expect(find.byKey(const Key('profile-skills')), findsNothing);
      expect(find.byKey(const Key('profile-public')), findsNothing);
      expect(find.text('Chưa thêm'), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile-phone')));
      await tester.pumpAndSettle();
      expect(find.text('phone /profile/phone'), findsOneWidget);
    });

    testWidgets('the phone row shows only the last 4 digits', (tester) async {
      final (auth, users) = await _signedIn(UserRole.customer);
      final contacts = FakeUserContactRepository()
        ..seed(auth.currentUser!.uid, const UserContact(phone: '0912345678'));
      await open(tester, auth, users, contacts: contacts);
      expect(find.text('•••• 5678'), findsOneWidget);
      expect(find.textContaining('091234'), findsNothing);
    });

    testWidgets('a phone of 4 digits or fewer is never shown, only "added"', (
      tester,
    ) async {
      final (auth, users) = await _signedIn(UserRole.customer);
      final contacts = FakeUserContactRepository()
        ..seed(auth.currentUser!.uid, const UserContact(phone: '1234'));
      await open(tester, auth, users, contacts: contacts);
      expect(find.text('Đã thêm'), findsOneWidget);
      expect(find.textContaining('1234'), findsNothing);
    });

    testWidgets('photographers see skills with the meter and public profile', (
      tester,
    ) async {
      final (auth, users) = await _signedIn(UserRole.photographer);
      final uid = auth.currentUser!.uid;
      final skills = FakeSkillsRepository()
        ..seed(
          uid,
          const PhotographerSkills(
            specialties: [SpecialtySkill(id: 'portrait')],
            languages: ['vi'],
          ),
        );
      await open(tester, auth, users, skills: skills);
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-skills')),
          matching: find.byType(CompletenessMeter),
        ),
        findsOneWidget,
      );
      final before = skills.loadCalls;
      expect(before, 1);
      await tester.tap(find.byKey(const Key('profile-skills')));
      await tester.pumpAndSettle();
      expect(find.text('skills'), findsOneWidget);
      expect(skills.loadCalls, before, reason: 'no reload while away');

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-skills')), findsOneWidget);
      expect(skills.loadCalls, before + 1, reason: 'reloaded on return');
      // The add-ons (#190) and verify (#135) rows push it below 800x600.
      await tester.ensureVisible(find.byKey(const Key('profile-public')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('profile-public')));
      await tester.pumpAndSettle();
      expect(find.text('public $uid'), findsOneWidget);
    });

    testWidgets('staff see Quản lý sự kiện in S09.02', (tester) async {
      final (auth, users) = await _signedIn(UserRole.customer);
      auth.staff = StaffRole.sales;
      await open(tester, auth, users);
      final row = find.byKey(const Key('settings-manage-events'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: row, matching: find.text('Quản lý sự kiện')),
        findsOneWidget,
      );
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('my events'), findsOneWidget);
    });

    testWidgets('people without a staff role do not see Quản lý sự kiện', (
      tester,
    ) async {
      final (auth, users) = await _signedIn(UserRole.photographer);
      await open(tester, auth, users);
      expect(find.byKey(const Key('settings-manage-events')), findsNothing);
    });

    testWidgets('staff see "Đăng nhập Web / Desktop" after "Người đã chặn"; '
        'it opens /scan?mode=web-login (#436)', (tester) async {
      final (auth, users) = await _signedIn(UserRole.customer);
      auth.staff = StaffRole.admin;
      await open(tester, auth, users);
      final row = find.byKey(const Key('settings-web-login'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: row, matching: find.text('Đăng nhập Web / Desktop')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: row,
          matching: find.text('Quét mã QR trên máy tính để vào dashboard'),
        ),
        findsOneWidget,
      );
      final blocked = find.byKey(const Key('settings-blocked'));
      final events = find.byKey(const Key('settings-manage-events'));
      expect(tester.getTopLeft(row).dy, greaterThan(tester.getTopLeft(blocked).dy));
      expect(tester.getTopLeft(row).dy, lessThan(tester.getTopLeft(events).dy));
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('stub /scan?mode=web-login'), findsOneWidget);
    });

    testWidgets('a plain customer has no "Đăng nhập Web / Desktop" row', (
      tester,
    ) async {
      final (auth, users) = await _signedIn(UserRole.customer);
      await open(tester, auth, users);
      expect(find.byKey(const Key('settings-web-login')), findsNothing);
    });

    testWidgets('sign-out button opens confirmation sheet; keep cancels', (
      tester,
    ) async {
      final (auth, users) = await _signedIn();
      await open(tester, auth, users);
      final btn = find.byKey(const Key('settings-sign-out'));
      await tester.scrollUntilVisible(btn, 100);
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();

      expect(
        find.text('Bạn có chắc chắn muốn đăng xuất không?'),
        findsOneWidget,
      );
      expect(find.text('Ở lại'), findsOneWidget);

      await tester.tap(find.text('Ở lại'));
      await tester.pumpAndSettle();

      expect(auth.currentUser, isNotNull);
      expect(find.text('Bạn có chắc chắn muốn đăng xuất không?'), findsNothing);
    });

    testWidgets('the sign-out sheet warns only when a walk was not sent', (
      tester,
    ) async {
      for (final unsent in [true, false]) {
        final (auth, users) = await _signedIn();
        await open(tester, auth, users, unsentWalks: unsent);
        final btn = find.byKey(const Key('settings-sign-out'));
        await tester.scrollUntilVisible(btn, 100);
        await tester.ensureVisible(btn);
        await tester.pumpAndSettle();
        await tester.tap(btn);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Bạn có chắc chắn muốn đăng xuất không?'),
          findsOneWidget,
        );
        expect(
          find.textContaining('Đường đi chưa gửi trên máy này sẽ bị xoá.'),
          unsent ? findsOneWidget : findsNothing,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('confirming sign-out signs the user out', (tester) async {
      final (auth, users) = await _signedIn();
      await open(tester, auth, users);
      final btn = find.byKey(const Key('settings-sign-out'));
      await tester.scrollUntilVisible(btn, 100);
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byType(AppButton),
          matching: find.text('Đăng xuất'),
        ),
      );
      await tester.pumpAndSettle();

      expect(auth.currentUser, isNull);
    });

    testWidgets('the Thông báo row opens /settings/notifications', (
      tester,
    ) async {
      final (auth, users) = await _signedIn(UserRole.customer);
      await open(tester, auth, users);
      final row = find.byKey(const Key('settings-notifications'));
      await tester.scrollUntilVisible(row, 100);
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      expect(find.text('Push, giờ yên lặng, nhắc buổi chụp'), findsOneWidget);
      await tester.tap(row);
      await tester.pumpAndSettle();
      expect(find.text('notification settings'), findsOneWidget);
    });

    testWidgets('the Thông báo group sits between the button style and '
        'Đăng xuất', (tester) async {
      tester.view.physicalSize = const Size(390, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final (auth, users) = await _signedIn(UserRole.customer);
      await open(tester, auth, users);
      double y(Finder f) => tester.getTopLeft(f).dy;
      expect(
        y(find.text('KIỂU NÚT CHÍNH')),
        lessThan(y(find.byKey(const Key('settings-notifications')))),
      );
      expect(
        y(find.byKey(const Key('settings-notifications'))),
        lessThan(y(find.byKey(const Key('settings-sign-out')))),
      );
    });

    testWidgets('"Quyền riêng tư & dữ liệu" opens /settings/privacy and customer sees custom subtitle', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final (auth, users) = await _signedIn(UserRole.customer);
      await open(tester, auth, users);

      expect(find.byKey(const Key('settings-group-paymentsData')), findsOneWidget);
      expect(find.text('THANH TOÁN VÀ DỮ LIỆU'), findsOneWidget);
      expect(find.byKey(const Key('settings-privacy')), findsOneWidget);
      expect(find.text('Tải bản sao dữ liệu, xoá tài khoản'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings-privacy')));
      await tester.pumpAndSettle();
      expect(find.text('privacy settings'), findsOneWidget);
    });

    testWidgets('S09.02 shows "Lịch sử thanh toán" first in the paymentsData group and opens /me/payments', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final (auth, users) = await _signedIn(UserRole.customer);
      await open(tester, auth, users);

      final history = find.byKey(const Key('settings-payment-history'));
      expect(history, findsOneWidget);
      expect(
        find.descendant(of: history, matching: find.text('Lịch sử thanh toán')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: history,
          matching: find.text('Khoản đã trả, đang giữ, đang hoàn'),
        ),
        findsOneWidget,
      );
      double y(Finder f) => tester.getTopLeft(f).dy;
      final group = find.byKey(const Key('settings-group-paymentsData'));
      expect(y(group), lessThan(y(history)));
      expect(
        y(history),
        lessThan(y(find.byKey(const Key('settings-privacy')))),
      );
      // Same card as the privacy row.
      GlassCard card(Finder f) => tester.widget<GlassCard>(
        find.ancestor(of: f, matching: find.byType(GlassCard)).first,
      );
      expect(
        identical(
          card(history),
          card(find.byKey(const Key('settings-privacy'))),
        ),
        isTrue,
      );

      await tester.tap(history);
      await tester.pumpAndSettle();
      expect(find.text('stub /me/payments'), findsOneWidget);
    });

    testWidgets('sign-out unregisters the device first', (tester) async {
      final (auth, users) = await _signedIn();
      final devices = FakeDeviceRegistry();
      final hold = Completer<void>();
      devices.holdUnregister = hold;
      await open(tester, auth, users, devices: devices);
      final uid = auth.currentUser!.uid;
      final btn = find.byKey(const Key('settings-sign-out'));
      await tester.scrollUntilVisible(btn, 100);
      await tester.ensureVisible(btn);
      await tester.pumpAndSettle();
      await tester.tap(btn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AppButton),
          matching: find.text('Đăng xuất'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(devices.unregistered, [uid]);
      expect(auth.currentUser, isNotNull, reason: 'still waiting for it');
      hold.complete();
      await tester.pumpAndSettle();
      expect(auth.currentUser, isNull);
    });
  });

  group('S09.02 order and flagged rows', () {
    /// Opens S09.02 for a photographer of [type] (null: customer) on a tall
    /// view, so every row is built.
    Future<(FakeAuthRepository, FakeUserRepository)> open(
      WidgetTester tester, {
      ProviderType? type,
      String? district,
      bool flags = false,
      Size size = const Size(390, 3000),
      double textScale = 1.0,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      if (textScale != 1.0) {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final (auth, users) = await _signedIn(
        type == null ? UserRole.customer : UserRole.photographer,
      );
      final uid = auth.currentUser!.uid;
      await tester.pumpWidget(
        await _app(
          auth: auth,
          users: users,
          prefs: prefs,
          flags: flags,
          profiles: FakePublicProfileRepository([
            if (type != null)
              PhotographerProfile(
                summary: fixturePhotographer(
                  uid,
                  providerType: type,
                  studioDistrict: district,
                ),
              ),
          ]),
        ),
      );
      await tester.pumpAndSettle();
      return (auth, users);
    }

    double y(WidgetTester tester, String key) =>
        tester.getTopLeft(find.byKey(Key(key))).dy;

    Future<void> tapRow(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }

    testWidgets('groups appear in settingsGroupOrder and Đăng xuất is last', (
      tester,
    ) async {
      // Tall enough for every group of a studio owner, whose account group
      // also has "Đăng nhập Web / Desktop" (#436).
      await open(
        tester,
        type: ProviderType.studio,
        district: 'Quận 1',
        size: const Size(390, 3600),
      );
      final present = [
        for (final name in settingsGroupOrder)
          if (find.byKey(Key('settings-group-$name')).evaluate().isNotEmpty)
            name,
      ];
      expect(
        present,
        containsAllInOrder(<String>[
          'account',
          'mode',
          'appearance',
          'buttonStyle',
          'notifications',
          'signOut',
        ]),
      );
      final ys = [
        for (final name in present) y(tester, 'settings-group-$name'),
      ];
      for (var i = 1; i < ys.length; i++) {
        expect(
          ys[i],
          greaterThan(ys[i - 1]),
          reason: '${present[i]} after ${present[i - 1]}',
        );
      }
      expect(present.last, 'signOut');
      expect(
        find.descendant(
          of: find.byKey(const Key('settings-group-signOut')),
          matching: find.byKey(const Key('settings-sign-out')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('photographer rows in order: Kỹ năng, Hình thức nhận việc, '
        'Giải thưởng, Xem hồ sơ công khai', (tester) async {
      await open(tester, type: ProviderType.individual);
      final keys = [
        'settings-edit-profile',
        'profile-phone',
        'profile-skills',
        'profile-provider-type',
        'profile-awards',
        'profile-public',
      ];
      for (var i = 1; i < keys.length; i++) {
        expect(
          y(tester, keys[i]),
          greaterThan(y(tester, keys[i - 1])),
          reason: '${keys[i]} after ${keys[i - 1]}',
        );
      }
    });

    testWidgets('a studio has "Địa chỉ studio" showing its district; it opens '
        '/setup/4?from=settings', (tester) async {
      await open(tester, type: ProviderType.studio, district: 'Quận 1');
      const key = 'settings-studio-address';
      expect(y(tester, key), greaterThan(y(tester, 'profile-provider-type')));
      expect(y(tester, key), lessThan(y(tester, 'profile-awards')));
      final row = find.byKey(const Key(key));
      expect(
        find.descendant(of: row, matching: find.text('Địa chỉ studio')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('Quận 1')),
        findsOneWidget,
      );
      await tapRow(tester, key);
      expect(find.text('stub /setup/4?from=settings'), findsOneWidget);
    });

    testWidgets('an individual has no address row', (tester) async {
      await open(tester, type: ProviderType.individual);
      expect(find.byKey(const Key('profile-provider-type')), findsOneWidget);
      expect(find.byKey(const Key('settings-studio-address')), findsNothing);
    });

    testWidgets('a studio owner sees "Đăng nhập Web / Desktop" (#436); an '
        'individual photographer does not', (tester) async {
      await open(tester, type: ProviderType.studio, district: 'Quận 1');
      expect(find.byKey(const Key('settings-web-login')), findsOneWidget);
      await tapRow(tester, 'settings-web-login');
      expect(find.text('stub /scan?mode=web-login'), findsOneWidget);
    });

    testWidgets('an individual photographer has no web login row', (
      tester,
    ) async {
      await open(tester, type: ProviderType.individual);
      expect(find.byKey(const Key('profile-provider-type')), findsOneWidget);
      expect(find.byKey(const Key('settings-web-login')), findsNothing);
    });

    testWidgets('a studio without district reads "Chưa có địa chỉ"', (
      tester,
    ) async {
      await open(tester, type: ProviderType.studio);
      expect(
        find.descendant(
          of: find.byKey(const Key('settings-studio-address')),
          matching: find.text('Chưa có địa chỉ'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('studio rows show without overrides since #136; the verify '
        'row is shown', (tester) async {
      for (final (type, shown, hidden) in [
        (
          ProviderType.individual,
          'settings-my-studio',
          'settings-studio-members',
        ),
        (ProviderType.studio, 'settings-studio-members', 'settings-my-studio'),
      ]) {
        await open(tester, type: type);
        expect(find.byKey(Key(shown)), findsOneWidget, reason: '$type');
        expect(find.byKey(Key(hidden)), findsNothing, reason: '$type');
        // `/verify/start` exists since #135: its row shows without overrides.
        expect(find.byKey(const Key('settings-verify')), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('with the flags on they open their routes', (tester) async {
      await open(tester, type: ProviderType.individual, flags: true);
      expect(find.byKey(const Key('settings-studio-members')), findsNothing);
      expect(
        y(tester, 'settings-verify'),
        greaterThan(y(tester, 'profile-awards')),
      );
      expect(
        y(tester, 'settings-my-studio'),
        greaterThan(y(tester, 'settings-verify')),
      );
      expect(
        y(tester, 'profile-public'),
        greaterThan(y(tester, 'settings-my-studio')),
      );
      // No relation in the fake studio repository: not in a studio.
      expect(find.text('Chưa ở studio nào'), findsOneWidget);
      await tapRow(tester, 'settings-my-studio');
      expect(find.text('stub /me/studio'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      await open(tester, type: ProviderType.studio, flags: true);
      expect(find.byKey(const Key('settings-my-studio')), findsNothing);
      expect(find.text('Mời thợ, giao việc cho thành viên'), findsOneWidget);
      await tapRow(tester, 'settings-studio-members');
      expect(find.text('stub /studio/members'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      await open(tester, type: ProviderType.studio, flags: true);
      expect(
        find.text('Xác minh danh tính để bắt đầu nhận đơn'),
        findsOneWidget,
      );
      await tapRow(tester, 'settings-verify');
      expect(find.text('stub /verify/start'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());

      // Customers never see them.
      await open(tester, flags: true);
      expect(find.byKey(const Key('settings-verify')), findsNothing);
      expect(find.byKey(const Key('settings-my-studio')), findsNothing);
    });

    testWidgets('the sign-out confirm button is red', (tester) async {
      await open(tester);
      await tapRow(tester, 'settings-sign-out');
      final confirm = find.descendant(
        of: find.ancestor(
          of: find.text('Đăng xuất'),
          matching: find.byType(AppButton),
        ),
        matching: find.byType(FilledButton),
      );
      expect(confirm, findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(confirm)
            .style
            ?.backgroundColor
            ?.resolve({}),
        AppColors.error,
      );
      final signOut = tester.widget<TextButton>(
        find.byKey(const Key('settings-sign-out')),
      );
      expect(
        signOut.style?.foregroundColor?.resolve({}),
        Theme.of(tester.element(find.byType(SettingsScreen))).colorScheme.error,
      );
    });

    testWidgets('fits 320dp at 1.3x text for a studio with all flags on', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await open(
        tester,
        type: ProviderType.studio,
        district: 'Thành phố Thủ Đức',
        flags: true,
        // Tall enough for every group, S30's organizer rows and #436's
        // "Đăng nhập Web / Desktop" included.
        size: const Size(320, 5800),
        textScale: 1.3,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('settings-studio-members')), findsOneWidget);
      expect(find.byKey(const Key('settings-sign-out')), findsOneWidget);
      expect(find.text('Ảnh đại diện làm mờ'), findsOneWidget);
    });
  });
}
