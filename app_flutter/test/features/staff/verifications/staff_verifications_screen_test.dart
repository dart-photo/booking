import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';

import '../../../support/staff_app.dart';
import '../../../support/staff_money_fixtures.dart';
import '../../../support/staff_world.dart';

const _path = '/internal/staff/verifications';

void main() {
  late FakeStaffWorld w;

  setUp(() {
    w = FakeStaffWorld();
    w.api.routes.addAll({
      'GET /v1/staff/verifications': (r) => (
        200,
        pageJson([
          if (r.url.queryParameters['tab'] == 'identity') ...[
            verificationRowJson('v1', flags: ['late'], lateHours: 7),
            verificationRowJson('v2', flags: ['late']),
            verificationRowJson(
              'v3',
              name: 'Lê Quỳnh',
              attempt: 2,
              flags: ['duplicate'],
            ),
          ],
        ]),
      ),
      'GET /v1/staff/verifications/counts': (_) => (
        200,
        {
          'identity': 3,
          'business': 0,
          'revoked': 4,
          'identityLate': 2,
          'businessLate': 0,
        },
      ),
    });
  });

  Finder row(String id) => find.byKey(Key('staff-verification-$id'));
  Finder inRow(String id, String text) =>
      find.descendant(of: row(id), matching: find.text(text));

  testWidgets('who waits, for how long, and the warnings', (tester) async {
    await pumpStaffApp(tester, w, _path);
    expect(find.text('Danh tính · 3'), findsOneWidget);
    expect(inRow('v1', 'Hoàng Vũ'), findsOneWidget);
    expect(inRow('v1', 'Cá nhân · Đà Nẵng · lần 1'), findsOneWidget);
    expect(inRow('v1', 'Quá hạn · 7 giờ'), findsOneWidget);
    expect(inRow('v2', 'Quá hạn · dưới 1 giờ'), findsOneWidget);
    expect(inRow('v3', 'Cá nhân · Đà Nẵng · lần 2'), findsOneWidget);
    expect(inRow('v3', 'Trùng tài khoản'), findsOneWidget);
    expect(inRow('v3', '4 giờ'), findsOneWidget);
    expect(
      find.text('Giấy tờ tuỳ thân không mở trên điện thoại.'),
      findsOneWidget,
    );
    expect(find.textContaining(staffSecret), findsNothing);
    expect(find.byType(AppButton), findsNothing);

    await tester.tap(find.text('Doanh nghiệp · 0'));
    await FakeStaffWorld.settle(tester);
    expect(
      find.text('Không có studio nào chờ xác minh doanh nghiệp'),
      findsOneWidget,
    );
  });

  testWidgets('a row is text: a tap goes nowhere and asks for nothing', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final router = await pumpStaffApp(tester, w, _path);
    expect(
      tester.getSemantics(row('v1')),
      isSemantics(isButton: false, hasTapAction: false),
    );
    final calls = [...w.api.calls];
    await tester.tap(inRow('v1', 'Hoàng Vũ'));
    await tester.longPress(inRow('v1', 'Hoàng Vũ'));
    await FakeStaffWorld.settle(tester);
    expect(w.api.calls, calls);
    expect(router.routerDelegate.currentConfiguration.uri.toString(), _path);
    semantics.dispose();
  });

  testWidgets('a link to one person asks for nothing', (tester) async {
    await pumpStaffApp(tester, w, '$_path/v1');
    expect(w.api.calls.where((c) => c.contains('verifications/v1')), isEmpty);
    // GoRouter reports the unknown page by itself.
    tester.takeException();
  });

  testWidgets('fits a 200 % text scale on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpStaffApp(tester, w, _path, textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
