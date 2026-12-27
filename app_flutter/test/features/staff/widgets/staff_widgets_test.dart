import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/features/staff/widgets/dashboard_only_card.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';
import 'package:photobooking/features/staff/widgets/staff_reason_field.dart';

import '../../../support/screen_host.dart';

void main() {
  group('StaffReasonController', () {
    void check(String text, int length, bool valid) {
      final controller = StaffReasonController();
      addTearDown(controller.dispose);
      controller.text = text;
      expect(controller.length, length);
      expect(controller.valid.value, valid);
    }

    test('5 to 500', () {
      check('', 0, false);
      check('a' * 4, 4, false);
      check('a' * 5, 5, true);
      check('a' * 500, 500, true);
      check('a' * 501, 501, false);
    });

    test('trims before counting', () {
      check('  abcd \n', 4, false);
      check(' ${'a' * 500}\n', 500, true);
      check('        ', 0, false);
    });

    test('a joined emoji and a decomposed letter are one character', () {
      const family = '👨‍👩‍👧‍👦';
      check(family * 4, 4, false);
      check(family * 5, 5, true);
      check(family * 500, 500, true);
      check(family * 501, 501, false);
      check('e\u0302\u0301' * 4, 4, false);
    });

    test('starts valid with a valid text; sends it trimmed', () {
      final controller = StaffReasonController(text: '  Sai tên  ');
      addTearDown(controller.dispose);
      expect(controller.valid.value, isTrue);
      expect(controller.reason, 'Sai tên');
    });
  });

  testWidgets('the reason field counts, and marks a text that is too long '
      'without cutting it', (tester) async {
    final controller = StaffReasonController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      screenApp(
        home: Scaffold(body: StaffReasonField(controller: controller)),
      ),
    );
    expect(find.text('Lý do (chỉ nhân viên thấy)'), findsOneWidget);
    expect(find.text('Từ 5 đến 500 ký tự'), findsOneWidget);
    expect(find.text('0/500'), findsOneWidget);

    InputDecoration decoration() =>
        tester.widget<TextField>(find.byType(TextField)).decoration!;
    await tester.enterText(find.byType(TextField), 'a' * 501);
    await tester.pump();
    expect(find.text('501/500'), findsOneWidget);
    expect(controller.reason, hasLength(501));
    expect(decoration().errorText, isNotNull);

    await tester.enterText(find.byType(TextField), 'a' * 36);
    await tester.pump();
    expect(find.text('36/500'), findsOneWidget);
    expect(decoration().errorText, isNull);
  });

  testWidgets('the dashboard card is text, not a button', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      screenApp(
        textScale: 2,
        home: const Scaffold(
          body: SizedBox(
            width: 320,
            child: DashboardOnlyCard(
              body: 'Giấy tờ tuỳ thân không mở trên điện thoại.',
            ),
          ),
        ),
      ),
    );
    final node = tester.getSemantics(find.byType(DashboardOnlyCard));
    expect(node.label, contains('Làm trên dashboard'));
    expect(node.label, contains('Giấy tờ tuỳ thân'));
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    expect(node.flagsCollection.isButton, isFalse);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  group('OverdueLabel', () {
    final now = DateTime.utc(2026, 12, 27, 12);

    Future<void> pump(WidgetTester tester, Duration waited) =>
        tester.pumpWidget(
          screenApp(
            overrides: [clockProvider.overrideWithValue(() => now)],
            home: Scaffold(
              body: OverdueLabel(
                since: now.subtract(waited),
                lateAfter: const Duration(hours: 72),
              ),
            ),
          ),
        );

    for (final (waited, text) in const [
      (Duration(minutes: -3), '1 phút'),
      (Duration(minutes: 40), '40 phút'),
      (Duration(minutes: 60), '1 giờ'),
      (Duration(hours: 47, minutes: 59), '47 giờ'),
      (Duration(hours: 48), '2 ngày'),
      (Duration(hours: 72), '3 ngày'),
      (Duration(hours: 72, minutes: 1), 'Chờ 72 giờ'),
      (Duration(hours: 100), 'Chờ 100 giờ'),
    ]) {
      testWidgets('$waited reads "$text"', (tester) async {
        await pump(tester, waited);
        expect(find.text(text), findsOneWidget);
      });
    }

    testWidgets('overdue is said to a screen reader', (tester) async {
      await pump(tester, const Duration(hours: 73));
      expect(find.bySemanticsLabel('Quá hạn, đã chờ 73 giờ'), findsOneWidget);
    });
  });
}
