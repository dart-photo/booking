import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';

import '../../../support/staff_app.dart';
import '../../../support/staff_money_fixtures.dart';
import '../../../support/staff_world.dart';

const _path = '/internal/staff/payouts/p1';
const _list = 'GET /v1/staff/payouts';
const _detail = 'GET /v1/staff/payouts/p1';
const _post = 'POST /v1/staff/payouts/p1/hold';

void main() {
  late FakeStaffWorld w;
  late String status;

  setUp(() {
    w = FakeStaffWorld(role: 'finance');
    status = 'needs_approval';
    w.api.routes.addAll({
      _list: (r) => (
        200,
        pageJson([
          if (r.url.queryParameters['tab'] == status) payoutRowJson('p1'),
        ]),
      ),
      'GET /v1/staff/payouts/counts': (_) => (
        200,
        {'needsApproval': 1, 'onHold': 1, 'failed': 0, 'processing': 0},
      ),
      _detail: (_) => (200, payoutDetailJson('p1', status: status)),
      _post: (_) {
        status = 'on_hold';
        return (200, {'status': 'done'});
      },
    });
  });

  final holdButton = find.byKey(const Key('staff-hold'));
  final confirm = find.byKey(const Key('hold-confirm'));
  final field = find.byType(TextField);
  Iterable<http.Request> holds() =>
      w.api.requests.where((r) => r.method == 'POST');
  int reads(String call) => w.api.calls.where((c) => c == call).length;
  (int, Object?) refuse(int code, String name) =>
      (code, {'code': name, 'message': 'x', 'requestId': 'r'});

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await FakeStaffWorld.settle(tester);
  }

  Future<void> openSheet(WidgetTester tester) async {
    await pumpStaffApp(tester, w, _path);
    await tap(tester, holdButton);
    expect(find.text('Tạm giữ 2.250.000₫ của Minh Trí?'), findsOneWidget);
  }

  String typed(WidgetTester tester) =>
      tester.widget<TextField>(field).controller!.text;
  bool canConfirm(WidgetTester tester) =>
      tester.widget<AppButton>(confirm).onPressed != null;

  testWidgets('the items, the sums and the state; no name from the papers', (
    tester,
  ) async {
    w.api.routes[_detail] = (_) => (
      200,
      payoutDetailJson(
        'p1',
        status: 'on_hold',
        holdReason: 'repeated_failure',
        failureReason: 'payos_X12',
      ),
    );
    await pumpStaffApp(tester, w, _path);
    for (final text in [
      'Minh Trí',
      'Tạm giữ',
      'Hệ thống tạm giữ sau nhiều lần chi lỗi',
      'Cổng thanh toán từ chối',
      'Mã lỗi: payos_X12',
      'Vietcombank •••• 6789',
      '11:05 27/12',
      'Các khoản (2)',
      '1.800.000₫',
      'Gộp 2.000.000₫ · thuế 200.000₫',
    ]) {
      expect(find.text(text), findsOneWidget, reason: text);
    }
    await tester.scrollUntilVisible(find.text('Làm trên dashboard'), 100);
    expect(find.text('−250.000₫'), findsOneWidget);
    expect(find.textContaining(staffSecret), findsNothing);
  });

  for (final (code, shown) in [
    ('pending', true),
    ('needs_approval', true),
    ('on_hold', false),
    ('processing', false),
    ('paid', false),
    ('failed', false),
    ('something_new', false),
  ]) {
    testWidgets('$code ${shown ? 'can' : 'cannot'} be held; nothing else can '
        'be pressed', (tester) async {
      status = code;
      await pumpStaffApp(tester, w, _path);
      expect(find.text('Minh Trí'), findsOneWidget);
      expect(holdButton, shown ? findsOneWidget : findsNothing);
      expect(find.byType(AppButton), shown ? findsOneWidget : findsNothing);
    });
  }

  testWidgets('the reason: 5 to 500 characters, filled by a chip and still '
      'free to edit', (tester) async {
    await openSheet(tester);
    expect(canConfirm(tester), isFalse);
    await tester.enterText(field, '  abcd  ');
    await tester.pump();
    expect(canConfirm(tester), isFalse);
    await tester.enterText(field, 'x' * 501);
    await tester.pump();
    expect(canConfirm(tester), isFalse);

    await tester.enterText(field, '');
    await tap(tester, find.byKey(const Key('hold-reason-name')));
    expect(typed(tester), 'Tên tài khoản không khớp');
    expect(canConfirm(tester), isTrue);
    await tap(tester, find.byKey(const Key('hold-reason-fraud')));
    expect(typed(tester), 'Nghi gian lận');

    await tester.enterText(field, 'Nghi gian lận. Hai đơn cùng thẻ');
    await tap(tester, find.byKey(const Key('hold-reason-dispute')));
    expect(typed(tester), 'Đang có khiếu nại. Hai đơn cùng thẻ');
    await tap(tester, find.byKey(const Key('hold-reason-other')));
    expect(typed(tester), 'Hai đơn cùng thẻ');
    expect(holds(), isEmpty);
  });

  testWidgets('closing the sheet holds nothing', (tester) async {
    await openSheet(tester);
    await tap(tester, find.text('Huỷ'));
    expect(field, findsNothing);
    expect(holds(), isEmpty);
    expect(reads(_detail), 1);
  });

  testWidgets('held from the list: back there on "Tạm giữ", read again', (
    tester,
  ) async {
    await pumpStaffApp(tester, w, '/internal/staff/payouts');
    await tap(tester, find.byKey(const Key('staff-payout-p1')));
    await tap(tester, holdButton);
    await tap(tester, find.byKey(const Key('hold-reason-fraud')));
    await tap(tester, confirm);
    await FakeStaffWorld.settle(tester);
    expect(jsonDecode(holds().single.body), {'reason': 'Nghi gian lận'});
    expect(find.text('Đã tạm giữ'), findsOneWidget);
    expect(holdButton, findsNothing);
    expect(w.api.requests.last.url.path, contains('/payouts'));
    expect(
      tester
          .widgetList<SegmentedTabs<Object?>>(
            find.byWidgetPredicate((x) => x is SegmentedTabs),
          )
          .single
          .value
          .toString(),
      contains('onHold'),
    );
    expect(find.byKey(const Key('staff-payout-p1')), findsOneWidget);
  });

  testWidgets('held from a link: goes to the tab "Tạm giữ"', (tester) async {
    final router = await pumpStaffApp(tester, w, _path);
    await tap(tester, holdButton);
    await tap(tester, find.byKey(const Key('hold-reason-fraud')));
    await tap(tester, confirm);
    await FakeStaffWorld.settle(tester);
    expect(
      router.routerDelegate.currentConfiguration.uri.toString(),
      '/internal/staff/payouts?tab=on_hold',
    );
    expect(find.byKey(const Key('staff-payout-p1')), findsOneWidget);
  });

  for (final (code, name) in [
    (409, 'conflict'),
    (409, 'not_eligible'),
    (404, 'not_found'),
  ]) {
    testWidgets('$name: says it has changed and reads it again', (
      tester,
    ) async {
      await openSheet(tester);
      w.api.routes[_post] = (_) {
        status = 'processing';
        return refuse(code, name);
      };
      await tap(tester, find.byKey(const Key('hold-reason-fraud')));
      await tap(tester, confirm);
      await FakeStaffWorld.settle(tester);
      expect(field, findsNothing);
      expect(find.text('Khoản này vừa đổi trạng thái'), findsOneWidget);
      expect(reads(_detail), 2);
      expect(find.text('Đang xử lý'), findsOneWidget);
      expect(holdButton, findsNothing);
    });
  }

  testWidgets('a lost answer: the text stays, the same key goes again; a new '
      'reason has a new key', (tester) async {
    await openSheet(tester);
    final ok = w.api.routes[_post]!;
    w.api.routes[_post] = (_) => throw http.ClientException('down');
    await tester.enterText(field, 'Tên khác trên thẻ');
    await tester.pump();
    await tap(tester, confirm);
    expect(find.byKey(const Key('hold-error')), findsOneWidget);
    expect(typed(tester), 'Tên khác trên thẻ');
    await tap(tester, confirm);
    await tester.enterText(field, 'Tên khác trên thẻ ngân hàng');
    await tester.pump();
    w.api.routes[_post] = ok;
    await tap(tester, confirm);
    await FakeStaffWorld.settle(tester);
    final keys = [for (final r in holds()) r.headers['idempotency-key']];
    expect(keys, hasLength(3));
    expect(keys[0], isNotEmpty);
    expect(keys[1], keys[0]);
    expect(keys[2], isNot(keys[0]));
    expect(find.text('Đã tạm giữ'), findsOneWidget);
  });

  testWidgets('too many requests: later, with the text kept', (tester) async {
    await openSheet(tester);
    w.api.routes[_post] = (_) => refuse(429, 'resource_exhausted');
    await tap(tester, find.byKey(const Key('hold-reason-fraud')));
    await tap(tester, confirm);
    expect(find.textContaining('Thử lại sau ít phút'), findsOneWidget);
    expect(typed(tester), 'Nghi gian lận');
    expect(canConfirm(tester), isTrue);
  });

  testWidgets('a refused session closes the sheet and locks', (tester) async {
    await openSheet(tester);
    w.api.routes[_post] = (_) => refuse(403, 'mfa_required');
    await tap(tester, find.byKey(const Key('hold-reason-fraud')));
    await tap(tester, confirm);
    await FakeStaffWorld.settle(tester);
    expect(field, findsNothing);
    expect(find.byKey(const Key('staff-locked')), findsOneWidget);
  });

  testWidgets('offline after it was read: it stays, holding is off', (
    tester,
  ) async {
    await pumpStaffApp(tester, w, _path);
    w.api.routes[_detail] = (_) => throw http.ClientException('down');
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await FakeStaffWorld.settle(tester);
    await FakeStaffWorld.settle(tester);
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.text('Minh Trí'), findsOneWidget);
    expect(tester.widget<AppButton>(holdButton).onPressed, isNull);
  });

  testWidgets('one that is gone has nothing to try again', (tester) async {
    w.api.routes.remove(_detail);
    await pumpStaffApp(tester, w, _path);
    expect(find.text('Vừa được xử lý'), findsOneWidget);
    expect(find.byKey(const Key('error-retry')), findsNothing);
  });

  testWidgets('page and sheet fit a 200 % text scale on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpStaffApp(tester, w, _path, textScale: 2);
    expect(tester.takeException(), isNull);
    await tap(tester, holdButton);
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(confirm);
    expect(tester.takeException(), isNull);
  });
}
