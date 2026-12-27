import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/features/staff/disputes/staff_disputes_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';

import '../../../support/screen_host.dart';
import '../../../support/staff_dispute_world.dart';
import '../../../support/staff_world.dart';

const _offline = 'Mất mạng. Có mạng lại mới xử lý được.';

void main() {
  late FakeStaffWorld w;
  late FakeDisputeDesk desk;

  setUp(() {
    w = FakeStaffWorld();
    desk = FakeDisputeDesk(w);
  });

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    final router = GoRouter(
      initialLocation: '$staffHomePath/disputes',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile')),
        ),
        GoRoute(
          path: '$staffHomePath/disputes',
          builder: (_, _) => StaffGate(
            queue: StaffQueue.disputes,
            builder: (_) => const StaffDisputesScreen(),
          ),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => Scaffold(
                appBar: AppBar(leading: const BackButton()),
                body: Text('dispute ${s.pathParameters['id']}'),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: w.overrides,
        textScale: textScale,
      ),
    );
    await FakeStaffWorld.settle(tester);
  }

  Finder row(String id) => find.byKey(Key('staff-dispute-$id'));
  Finder inRow(String id, String text) =>
      find.descendant(of: row(id), matching: find.text(text));

  testWidgets('says how long each waits, and for whom', (tester) async {
    desk
      ..add(
        disputeRow(
          'd1xxaaaa',
          ageHours: 80,
          overdue: true,
          awaitingStaff: true,
        ),
      )
      ..add(disputeRow('d2xxk7q2', providerSilent: true))
      ..add(disputeRow('d3xxcccc', ageHours: 72));
    await pump(tester);
    expect(w.shield.holders, 1);
    expect(find.text('Đang mở · 3'), findsOneWidget);
    expect(inRow('d1xxaaaa', 'Quá hạn · 80 giờ'), findsOneWidget);
    expect(inRow('d1xxaaaa', 'Chờ hỗ trợ trả lời'), findsOneWidget);
    expect(inRow('d1xxaaaa', 'Thợ chưa phản hồi'), findsNothing);
    expect(inRow('d2xxk7q2', 'Chờ quyết định · 38 giờ'), findsOneWidget);
    expect(inRow('d2xxk7q2', 'Thợ chưa phản hồi'), findsOneWidget);
    expect(inRow('d2xxk7q2', 'Chờ hỗ trợ trả lời'), findsNothing);
    expect(inRow('d2xxk7q2', 'Hoàng Vũ · Chụp gia đình'), findsOneWidget);
    expect(inRow('d2xxk7q2', '#K7Q2 · Khác ảnh mẫu'), findsOneWidget);
    // 72 hours is not late yet; the server decides.
    expect(inRow('d3xxcccc', 'Chờ quyết định · 72 giờ'), findsOneWidget);
  });

  testWidgets('the other tab, and the empty ones', (tester) async {
    await pump(tester);
    expect(find.text('Không còn khiếu nại nào đang mở'), findsOneWidget);
    desk.add(disputeRow('d9xxdddd', open: false));
    await tester.tap(find.text('Đã xử lý'));
    await FakeStaffWorld.settle(tester);
    expect(inRow('d9xxdddd', 'Đã xử lý · 10:30'), findsOneWidget);
    expect(find.textContaining('Chờ quyết định'), findsNothing);
    desk.disputes.clear();
    await w.pass(tester, staffDisputesRefreshEvery);
    expect(find.text('Chưa có khiếu nại nào vừa xử lý'), findsOneWidget);
  });

  testWidgets('the next page loads at the end; a refresh keeps both', (
    tester,
  ) async {
    desk.pageSize = 12;
    for (var i = 10; i < 30; i++) {
      desk.add(disputeRow('d-aaaa$i'));
    }
    await pump(tester);
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -5000));
      await FakeStaffWorld.settle(tester);
    }
    expect(row('d-aaaa29'), findsOneWidget);
    expect(desk.reads(''), 2);
    await w.pass(tester, staffDisputesRefreshEvery);
    expect(desk.reads(''), 4);
    expect(row('d-aaaa29'), findsOneWidget);
  });

  testWidgets('opens one, and reads again on return', (tester) async {
    desk.add(disputeRow('d2xxk7q2'));
    await pump(tester);
    await tester.tap(row('d2xxk7q2'));
    await FakeStaffWorld.settle(tester);
    expect(find.text('dispute d2xxk7q2'), findsOneWidget);
    desk.disputes.clear();
    await tester.tap(find.byType(BackButton));
    await FakeStaffWorld.settle(tester);
    await FakeStaffWorld.settle(tester);
    expect(row('d2xxk7q2'), findsNothing);
  });

  testWidgets('offline keeps the list under a banner; a refused role leaves '
      'nothing', (tester) async {
    desk.add(disputeRow('d2xxk7q2'));
    await pump(tester);
    desk.offline = true;
    await w.pass(tester, staffDisputesRefreshEvery);
    expect(find.text(_offline), findsOneWidget);
    expect(row('d2xxk7q2'), findsOneWidget);
    desk
      ..offline = false
      ..refuse = (403, 'mfa_required');
    await w.pass(tester, staffDisputesRefreshEvery);
    expect(find.byKey(const Key('staff-locked')), findsOneWidget);
    expect(row('d2xxk7q2'), findsNothing);
  });

  testWidgets('fits a 200 % text scale on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    desk.add(
      disputeRow(
        'd1xxaaaa',
        ageHours: 80,
        overdue: true,
        awaitingStaff: true,
        providerSilent: true,
      ),
    );
    await pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    expect(row('d1xxaaaa'), findsOneWidget);
  });
}
