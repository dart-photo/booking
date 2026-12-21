import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/l10n_delegates.dart';
import 'package:photobooking/core/widgets/app_button.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/features/auth/login_screen.dart';
import 'package:photobooking/l10n/app_localizations.dart';

Widget _wrap(Widget child, AuthRepository repo) => ProviderScope(
  overrides: [authRepositoryProvider.overrideWithValue(repo)],
  child: MaterialApp(
    locale: const Locale('vi'),
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: child,
  ),
);

class _PendingGoogle extends FakeAuthRepository {
  final pending = Completer<AuthUser>();
  @override
  Future<AuthUser> signInWithGoogle() => pending.future;
}

void main() {
  testWidgets('a TOTP account signs in after the code', (tester) async {
    final repo = FakeAuthRepository();
    await repo.registerWithEmail('a@b.vn', 'password1', 'Lan');
    await repo.signOut();
    repo.totpCode = '123456';
    await tester.pumpWidget(_wrap(const LoginScreen(), repo));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('email')), 'a@b.vn');
    await tester.enterText(find.byKey(const Key('password')), 'password1');
    await tester.ensureVisible(find.byKey(const Key('login')));
    await tester.tap(find.byKey(const Key('login')));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('Xác thực hai bước'), findsOneWidget);
    expect(repo.currentUser, isNull);
    await tester.enterText(find.byKey(const Key('totp-code')), '123456');
    await tester.pump(const Duration(milliseconds: 600));
    expect(repo.currentUser?.email, 'a@b.vn');
    expect(find.text('Xác thực hai bước'), findsNothing);
  });

  testWidgets('wrong password shows the specific Vietnamese message', (
    tester,
  ) async {
    final repo = FakeAuthRepository();
    await repo.registerWithEmail('a@b.vn', 'password1', 'Lan');
    await repo.signOut();
    await tester.pumpWidget(_wrap(const LoginScreen(), repo));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('email')), 'a@b.vn');
    await tester.enterText(find.byKey(const Key('password')), 'wrongpass');
    await tester.ensureVisible(find.byKey(const Key('login')));
    await tester.tap(find.byKey(const Key('login')));
    await tester.pumpAndSettle();
    expect(find.text('Email hoặc mật khẩu không đúng.'), findsOneWidget);
  });
  testWidgets(
    'cancelled Google sign-in shows no error and re-enables buttons',
    (tester) async {
      await tester.pumpWidget(
        _wrap(const LoginScreen(), FakeAuthRepository(cancelSocial: true)),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('google')));
      await tester.tap(find.byKey(const Key('google')));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
      final btn = tester.widget<AppButton>(find.byKey(const Key('login')));
      expect(btn.loading, isFalse);
      expect(btn.onPressed, isNotNull);
    },
  );
  testWidgets('only the tapped button spins; the rest are disabled', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), _PendingGoogle()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('google')));
    await tester.tap(find.byKey(const Key('google')));
    await tester.pump();
    AppButton btn(String k) => tester.widget<AppButton>(find.byKey(Key(k)));
    expect(btn('google').loading, isTrue);
    expect(btn('login').loading, isFalse);
    expect(btn('login').onPressed, isNull);
    expect(btn('facebook').onPressed, isNull);
    final email = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const Key('email')),
        matching: find.byType(TextField),
      ),
    );
    expect(email.enabled, isFalse);
  });
  testWidgets(
    'the sign-up row reads "Chưa có tài khoản? Đăng ký" and opens /register',
    (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const LoginScreen()),
          GoRoute(
            path: '/register',
            builder: (_, _) => const Scaffold(body: Text('register-stub')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            locale: const Locale('vi'),
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có tài khoản?'), findsOneWidget);
      final link = find.byKey(const Key('register'));
      expect(
        find.descendant(of: link, matching: find.text('Đăng ký')),
        findsOneWidget,
      );
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(find.text('register-stub'), findsOneWidget);
    },
  );
  testWidgets('sign-up link is disabled while signing in', (tester) async {
    await tester.pumpWidget(_wrap(const LoginScreen(), _PendingGoogle()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('google')));
    await tester.tap(find.byKey(const Key('google')));
    await tester.pump();
    expect(
      tester.widget<TextButton>(find.byKey(const Key('register'))).onPressed,
      isNull,
    );
  });

  group('Sign in with Apple', () {
    tearDown(() => debugDefaultTargetPlatformOverride = null);

    testWidgets('iOS shows the Apple button and it signs in', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      final repo = FakeAuthRepository();
      await tester.pumpWidget(_wrap(const LoginScreen(), repo));
      await tester.pumpAndSettle();
      expect(find.text('Tiếp tục với Apple'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('apple')));
      await tester.tap(find.byKey(const Key('apple')));
      await tester.pumpAndSettle();
      expect(repo.currentUser?.uid, startsWith('apple-'));
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('Android has no Apple button', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      await tester.pumpWidget(_wrap(const LoginScreen(), FakeAuthRepository()));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('apple')), findsNothing);
      expect(find.byKey(const Key('google')), findsOneWidget);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
