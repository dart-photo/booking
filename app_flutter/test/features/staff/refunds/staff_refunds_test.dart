import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';

import '../../../support/staff_app.dart';
import '../../../support/staff_money_fixtures.dart';
import '../../../support/staff_world.dart';

const _path = '/internal/staff/refunds';
const _list = 'GET /v1/staff/refunds';

void main() {
  late FakeStaffWorld w;
  late bool staleDown;

  setUp(() {
    w = FakeStaffWorld(role: 'finance');
    staleDown = false;
    w.api.routes.addAll({
      _list: (r) => switch (r.url.queryParameters['tab']) {
        'failed' => (
          200,
          pageJson([
            refundRowJson('r1', failureReason: 'account_rejected'),
            refundRowJson(
              'r4',
              name: null,
              failureReason: 'payos_X12',
              createdAt: '2026-12-26T02:05:00.000Z',
            ),
          ]),
        ),
        'stale' when staleDown => throw http.ClientException('down'),
        'stale' => (
          200,
          pageJson([
            refundRowJson('r2', createdAt: '2026-12-26T07:05:00.000Z'),
          ]),
        ),
        'awaiting_account' => (
          200,
          pageJson([
            refundRowJson(
              'r3',
              name: 'Phạm Quân',
              createdAt: '2026-12-25T07:05:00.000Z',
            ),
          ]),
        ),
        final other => fail('asked for $other'),
      },
      'GET /v1/staff/refunds/counts': (_) =>
          (200, {'failed': 2, 'stale': 1, 'awaitingAccount': 1, 'longHold': 7}),
      'GET /v1/staff/refunds/r1': (_) => (200, refundDetailJson('r1')),
    });
  });

  Finder row(String id) => find.byKey(Key('staff-refund-$id'));
  Finder inRow(String id, String text) =>
      find.descendant(of: row(id), matching: find.text(text));
  void noWrites() => expect(w.api.calls, everyElement(startsWith('GET ')));

  testWidgets('failed refunds: who, how much, why and how long', (
    tester,
  ) async {
    await pumpStaffApp(tester, w, _path);
    expect(find.text('Lỗi · 2'), findsOneWidget);
    expect(find.text('Chờ lâu · 2'), findsOneWidget);
    expect(inRow('r1', 'Nguyễn Thanh Hà · 750.000₫'), findsOneWidget);
    expect(inRow('r1', 'Ngân hàng từ chối · đơn chụp'), findsOneWidget);
    expect(inRow('r1', '5 giờ'), findsOneWidget);
    expect(inRow('r4', 'Khách chưa rõ tên · 750.000₫'), findsOneWidget);
    expect(inRow('r4', 'Chờ 29 giờ'), findsOneWidget);
    expect(find.text('Gửi lại và ghi nhận hoàn thủ công.'), findsOneWidget);
    expect(find.byType(AppButton), findsNothing);
    noWrites();
  });

  testWidgets('"Chờ lâu": both lists, the longest wait first', (tester) async {
    await pumpStaffApp(tester, w, _path);
    await tester.tap(find.text('Chờ lâu · 2'));
    await FakeStaffWorld.settle(tester);
    expect(
      inRow('r3', 'Khách chưa chọn tài khoản nhận · đơn chụp'),
      findsOneWidget,
    );
    expect(inRow('r3', '2 ngày'), findsOneWidget);
    expect(
      inRow('r2', 'Chưa có kết quả từ cổng thanh toán · đơn chụp'),
      findsOneWidget,
    );
    expect(
      tester.getTopLeft(row('r3')).dy,
      lessThan(tester.getTopLeft(row('r2')).dy),
    );
  });

  testWidgets('one list down: the other is there and it says so', (
    tester,
  ) async {
    staleDown = true;
    await pumpStaffApp(tester, w, _path);
    await tester.tap(find.text('Chờ lâu · 2'));
    await FakeStaffWorld.settle(tester);
    expect(row('r3'), findsOneWidget);
    expect(find.text('Chưa tải được hết danh sách.'), findsOneWidget);
    staleDown = false;
    await tester.tap(find.byKey(const Key('staff-more')));
    await FakeStaffWorld.settle(tester);
    expect(row('r2'), findsOneWidget);
    expect(find.text('Chưa tải được hết danh sách.'), findsNothing);
    expect(find.byType(OfflineBanner), findsNothing);
  });

  testWidgets('the detail answers the customer and has no button', (
    tester,
  ) async {
    await pumpStaffApp(tester, w, _path);
    await tester.tap(row('r1'));
    await FakeStaffWorld.settle(tester);
    await FakeStaffWorld.settle(tester);
    for (final text in [
      'Cổng thanh toán từ chối',
      'Mã lỗi: payos_X12',
      '50% số đã trả',
      'Chuyển khoản đến muộn',
      'Vietcombank •••• 4321',
      '3 lần',
      '12:00 27/12',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    expect(find.textContaining(staffSecret), findsNothing);
    expect(find.byType(AppButton), findsNothing);
    noWrites();
  });

  testWidgets('list and detail fit a 200 % text scale on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = await pumpStaffApp(tester, w, _path, textScale: 2);
    expect(tester.takeException(), isNull);
    router.go('$_path/r1');
    await FakeStaffWorld.settle(tester);
    await FakeStaffWorld.settle(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Nguyễn Thanh Hà'), findsOneWidget);
  });
}
