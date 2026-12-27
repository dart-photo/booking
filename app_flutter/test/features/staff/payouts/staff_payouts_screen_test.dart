import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';

import '../../../support/staff_app.dart';
import '../../../support/staff_money_fixtures.dart';
import '../../../support/staff_world.dart';

const _path = '/internal/staff/payouts';
const _list = 'GET /v1/staff/payouts';
const _counts = 'GET /v1/staff/payouts/counts';

void main() {
  late FakeStaffWorld w;
  late Map<String, Map<String, Object?>> tabs;

  setUp(() {
    w = FakeStaffWorld(role: 'finance');
    tabs = {
      'needs_approval': pageJson([
        payoutRowJson('p1'),
        payoutRowJson(
          'p2',
          name: 'Studio Mây',
          amount: 12600000,
          awaiting: true,
          createdAt: '2026-12-26T04:05:00.000Z',
        ),
      ]),
      'on_hold': pageJson([payoutRowJson('p3', name: 'Lan Anh')]),
      'failed': pageJson([]),
    };
    w.api.routes[_list] = (r) => (200, tabs[r.url.queryParameters['tab']]);
    w.api.routes[_counts] = (_) =>
        (200, {'needsApproval': 2, 'onHold': 1, 'failed': 0, 'processing': 5});
  });

  Finder row(String id) => find.byKey(Key('staff-payout-$id'));
  Finder inRow(String id, String text) =>
      find.descendant(of: row(id), matching: find.text(text));
  int reads(String call) => w.api.calls.where((c) => c == call).length;

  testWidgets('who, how much, why, where to and how long', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpStaffApp(tester, w, _path);
    expect(w.shield.holders, greaterThan(0));
    for (final tab in ['Chờ duyệt · 2', 'Tạm giữ · 1', 'Lỗi · 0']) {
      expect(find.text(tab), findsOneWidget);
    }
    expect(inRow('p1', 'Minh Trí · 2.250.000₫'), findsOneWidget);
    expect(inRow('p1', 'Lần chi đầu'), findsOneWidget);
    expect(inRow('p1', 'Vietcombank •••• 6789'), findsOneWidget);
    expect(inRow('p1', '3 giờ'), findsOneWidget);
    expect(
      inRow('p2', 'Cần người thứ hai duyệt · Lần chi đầu'),
      findsOneWidget,
    );
    expect(inRow('p2', 'Chờ 27 giờ'), findsOneWidget);
    expect(find.text('Làm trên dashboard'), findsOneWidget);
    expect(
      tester.getSemantics(row('p1')),
      isSemantics(isButton: true, hasTapAction: true),
    );
    semantics.dispose();
  });

  testWidgets('each tab reads its own list; an empty one says so', (
    tester,
  ) async {
    await pumpStaffApp(tester, w, _path);
    await tester.tap(find.text('Tạm giữ · 1'));
    await FakeStaffWorld.settle(tester);
    expect(row('p3'), findsOneWidget);
    expect(row('p1'), findsNothing);
    await tester.tap(find.text('Lỗi · 0'));
    await FakeStaffWorld.settle(tester);
    expect(find.text('Không có khoản chi nào bị lỗi'), findsOneWidget);
  });

  testWidgets('a link opens its tab', (tester) async {
    await pumpStaffApp(tester, w, '$_path?tab=on_hold');
    expect(row('p3'), findsOneWidget);
  });

  testWidgets('without counts the tabs have no number', (tester) async {
    w.api.routes[_counts] = (_) =>
        (500, {'code': 'internal', 'message': 'x', 'requestId': 'r'});
    await pumpStaffApp(tester, w, _path);
    expect(find.text('Chờ duyệt'), findsOneWidget);
    expect(row('p1'), findsOneWidget);
  });

  testWidgets('"Xem thêm" adds the next page', (tester) async {
    w.api.routes[_list] = (r) => (
      200,
      r.url.queryParameters['after'] == 'c2'
          ? pageJson([payoutRowJson('p9')])
          : pageJson([payoutRowJson('p1')], next: 'c2'),
    );
    await pumpStaffApp(tester, w, _path);
    await tester.tap(find.text('Xem thêm'));
    await FakeStaffWorld.settle(tester);
    expect(row('p1'), findsOneWidget);
    expect(row('p9'), findsOneWidget);
    expect(find.byKey(const Key('staff-more')), findsNothing);
  });

  testWidgets('offline: the first read can be tried again; later the rows '
      'stay under the banner', (tester) async {
    final ok = w.api.routes[_list]!;
    void goOffline() =>
        w.api.routes[_list] = (_) => throw http.ClientException('down');
    goOffline();
    await pumpStaffApp(tester, w, _path);
    expect(find.byType(OfflineBanner), findsOneWidget);
    w.api.routes[_list] = ok;
    await tester.tap(find.byKey(const Key('error-retry')));
    await FakeStaffWorld.settle(tester);
    expect(find.byType(OfflineBanner), findsNothing);
    expect(row('p1'), findsOneWidget);

    goOffline();
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      1000,
    );
    await FakeStaffWorld.settle(tester);
    await FakeStaffWorld.settle(tester);
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(row('p1'), findsOneWidget);
    expect(reads(_counts), 3, reason: 'a refresh reads the counts too');
  });

  testWidgets('a refused session locks and removes the rows', (tester) async {
    await pumpStaffApp(tester, w, _path);
    w.api.routes[_list] = (_) =>
        (403, {'code': 'mfa_required', 'message': 'x', 'requestId': 'r'});
    await tester.tap(find.text('Tạm giữ · 1'));
    await FakeStaffWorld.settle(tester);
    expect(find.byKey(const Key('staff-locked')), findsOneWidget);
    expect(find.textContaining('Minh Trí'), findsNothing);
  });

  testWidgets('support has no payouts: no request', (tester) async {
    w.role = 'support';
    final GoRouter router = await pumpStaffApp(tester, w, '$_path/p1');
    expect(
      router.routerDelegate.currentConfiguration.last.matchedLocation,
      '/internal/staff',
    );
    expect(w.staffCalls.where((c) => c.contains('payouts')), isEmpty);
  });

  testWidgets('fits a 200 % text scale on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpStaffApp(tester, w, _path, textScale: 2);
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(find.text('Làm trên dashboard'), 100);
    expect(tester.takeException(), isNull);
  });
}
