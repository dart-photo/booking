import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:photobooking/core/l10n_delegates.dart';
import 'package:photobooking/core/widgets/app_button.dart';
import 'package:photobooking/data/auth/auth_error.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/features/auth/totp_sheet.dart';
import 'package:photobooking/l10n/app_localizations.dart';

class _Challenge implements SecondFactorChallenge {
  final tried = <String>[];
  @override
  Future<AuthUser> verify(String code) async {
    tried.add(code);
    if (code != '123456') throw const AuthException(AuthError.invalidCode);
    return const AuthUser(uid: 'u');
  }
}

void main() {
  late bool? result;
  late _Challenge challenge;

  Future<void> open(WidgetTester tester) async {
    result = null;
    challenge = _Challenge();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async =>
                result = await showTotpSheet(context, challenge),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 500));
  }

  AppButton confirm(WidgetTester t) =>
      t.widget<AppButton>(find.byKey(const Key('totp-confirm')));

  testWidgets('Xác nhận stays off until six digits', (tester) async {
    await open(tester);
    expect(find.text('Xác thực hai bước'), findsOneWidget);
    expect(find.text('Nhập mã 6 số trong ứng dụng xác thực.'), findsOneWidget);
    expect(confirm(tester).onPressed, isNull);
    await tester.enterText(find.byType(TextField), '12345');
    await tester.pump();
    expect(confirm(tester).onPressed, isNull);
    expect(challenge.tried, isEmpty);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump();
    // The sixth digit also sends the code.
    expect(challenge.tried, ['123456']);
  });

  testWidgets('a wrong code shows Mã không đúng', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), '000000');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Mã không đúng'), findsOneWidget);
    expect(result, isNull);
  });

  testWidgets('success pops true', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(challenge.tried, ['123456']);
    expect(result, isTrue);
    expect(find.text('Xác thực hai bước'), findsNothing);
  });
}
