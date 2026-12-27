// test/features/spot_walks/walk_consent_sheet_test.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/contact/external_launcher.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/features/spot_walks/walk_consent_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_consent_repository.dart';
import '../../support/screen_host.dart';

const _title = 'Góp đường đi khi dùng bản đồ?';
final _yes = find.byKey(const Key('walk-consent-yes'));
final _no = find.byKey(const Key('walk-consent-no'));
final _policy = find.byKey(const Key('walk-consent-policy'));

void main() {
  late SharedPreferences prefs;
  late FakeConsentRepository server;
  late FakeAuthRepository auth;
  late FakeExternalLauncher launcher;
  late List<WalkConsentAnswer> answers;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    server = FakeConsentRepository();
    auth = FakeAuthRepository(initialUser: const AuthUser(uid: 'a'));
    launcher = FakeExternalLauncher();
    answers = [];
  });

  Future<void> ask(
    WidgetTester tester, {
    bool enabled = true,
    String? policy = 'https://policy.test/privacy',
    Brightness brightness = Brightness.dark,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      screenApp(
        brightness: brightness,
        textScale: textScale,
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 27, 3)),
          authRepositoryProvider.overrideWithValue(auth),
          spotWalksEnabledProvider.overrideWithValue(enabled),
          consentRepositoryProvider.overrideWithValue(server),
          externalLauncherProvider.overrideWithValue(launcher),
          privacyPolicyUrlProvider.overrideWithValue(policy),
        ],
        home: Consumer(
          builder: (context, ref, _) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  answers.add(await askWalkConsent(context, ref)),
              child: const Text('ask'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
  }

  WalkConsent consent(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.text('ask')))
          .read(walkConsentProvider('a'));

  testWidgets('says what is recorded, in the words of the mock', (
    tester,
  ) async {
    await ask(tester);
    expect(find.text(_title), findsOneWidget);
    for (final text in [
      'Nếu bạn đồng ý, DartBooking ghi vị trí chính xác và thời điểm di '
          'chuyển của bạn khi bản đồ điểm chụp, bản đồ tìm nhau hoặc dẫn '
          'đường đang mở, để định hướng và nâng cao trải nghiệm bản đồ điểm '
          'chụp.',
      'Đường đi nằm trên máy tới khi bạn bấm "Gửi". Bản chưa gửi tự xoá sau '
          '7 ngày.',
      'Không ghi khi đã đóng bản đồ, khi app chạy nền hoặc khi bạn đã đăng '
          'xuất.',
      'Bản đã gửi: nhân viên có thẩm quyền có thể xem để kiểm tra; đường đi '
          'thô xoá sau 30 ngày kể từ khi có kết quả. Tên bạn và giờ bạn đi '
          'không công khai, không chia sẻ cho bên quảng cáo.',
      'Tắt bất cứ lúc nào ở Cài đặt → Quyền riêng tư. Không đồng ý vẫn dùng '
          'được bản đồ, dẫn đường và đặt lịch.',
    ]) {
      expect(find.text(text, findRichText: true), findsOneWidget, reason: text);
    }
    expect(server.attempts, 0);
  });

  testWidgets('"Đồng ý" and "Không đồng ý" are stored and sent', (
    tester,
  ) async {
    await ask(tester);
    await tester.tap(_yes);
    await tester.pumpAndSettle();
    expect(answers, [WalkConsentAnswer.granted]);
    expect(consent(tester), WalkConsent.granted);
    expect(find.text(_title), findsNothing);

    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    await tester.tap(_no);
    await tester.pumpAndSettle();
    expect(answers.last, WalkConsentAnswer.denied);
    expect(consent(tester), WalkConsent.denied);
    expect(server.puts.map((p) => p.granted), [true, false]);
    expect(server.puts.first.version, walkConsentVersion);
  });

  testWidgets('Back is no answer: nothing stored, nothing sent', (
    tester,
  ) async {
    await ask(tester);
    await tester.tap(find.byTooltip('Quay lại, chưa chọn'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(answers, [WalkConsentAnswer.dismissed, WalkConsentAnswer.dismissed]);
    expect(consent(tester), WalkConsent.unknown);
    expect(prefs.getKeys(), isEmpty);
    expect(server.attempts, 0);
  });

  testWidgets('signed out while asked: the answer counts for nobody', (
    tester,
  ) async {
    await ask(tester);
    await auth.signOut();
    await tester.tap(_yes);
    await tester.pumpAndSettle();
    expect(answers, [WalkConsentAnswer.dismissed]);
    expect(prefs.getKeys(), isEmpty);
  });

  testWidgets('not asked while walks are off or nobody is signed in', (
    tester,
  ) async {
    await ask(tester, enabled: false);
    expect(find.text(_title), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await auth.signOut();
    await ask(tester);
    expect(find.text(_title), findsNothing);
    expect(answers, [WalkConsentAnswer.dismissed, WalkConsentAnswer.dismissed]);
  });

  testWidgets('the policy opens outside the app; a failure is said', (
    tester,
  ) async {
    await ask(tester);
    await tester.ensureVisible(_policy);
    await tester.tap(_policy);
    await tester.pumpAndSettle();
    expect(launcher.opened, [Uri.parse('https://policy.test/privacy')]);
    expect(answers, isEmpty);

    await tester.pumpWidget(const SizedBox());
    launcher = FakeExternalLauncher(failOpen: true);
    await ask(tester);
    await tester.ensureVisible(_policy);
    await tester.tap(_policy);
    await tester.pumpAndSettle();
    expect(find.text('Chưa mở được chính sách, thử lại sau.'), findsOneWidget);
  });

  testWidgets('no link while the policy has no address', (tester) async {
    await ask(tester, policy: null);
    expect(_policy, findsNothing);
    expect(_yes, findsOneWidget);
  });

  for (final brightness in Brightness.values) {
    testWidgets('320 dp, text 1.3, ${brightness.name}: fits, equal buttons', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await ask(tester, brightness: brightness, textScale: 1.3);
      expect(tester.takeException(), isNull);

      expect(tester.getSize(_yes), tester.getSize(_no));
      expect(tester.getSize(_yes).height, greaterThanOrEqualTo(48));
      expect(tester.widget(_yes).runtimeType, tester.widget(_no).runtimeType);
      expect(find.byType(CtaSurface), findsNothing);
      await tester.scrollUntilVisible(_policy, 200);
      expect(tester.getSize(_policy).height, greaterThanOrEqualTo(48));
      expect(tester.takeException(), isNull);
    });
  }
}
