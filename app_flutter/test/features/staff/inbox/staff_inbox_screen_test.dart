import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/features/staff/inbox/staff_inbox_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';

import '../../../support/screen_host.dart';
import '../../../support/staff_support_world.dart';
import '../../../support/staff_world.dart';

const _list = 'GET /v1/staff/support/threads';

void main() {
  late FakeStaffWorld w;
  late FakeSupportDesk desk;

  void setWorld({String role = 'support'}) {
    w = FakeStaffWorld(role: role);
    desk = FakeSupportDesk(w);
  }

  setUp(setWorld);

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    final router = GoRouter(
      initialLocation: '$staffHomePath/inbox',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile')),
        ),
        GoRoute(
          path: '$staffHomePath/inbox',
          builder: (_, _) => StaffGate(
            queue: StaffQueue.inbox,
            builder: (_) => const StaffInboxScreen(),
          ),
          routes: [
            GoRoute(
              path: ':id',
              builder: (_, s) => Scaffold(
                appBar: AppBar(),
                body: Text('thread ${s.pathParameters['id']}'),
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

  int reads() => w.api.calls.where((c) => c == _list).length;
  Finder row(String id) => find.byKey(Key('staff-thread-$id'));
  Finder inRow(String id, String text) =>
      find.descendant(of: row(id), matching: find.text(text));

  void addThree() {
    final late = desk.add(DeskThread('t1', waited: const Duration(hours: 14)));
    desk.say(late, 'Mình muốn đổi ngày chụp');
    final dispute = desk.add(
      DeskThread(
        't2',
        kind: 'dispute',
        owner: null,
        disputeId: '01JDISPUTEXXXXXXXXXXXXK7Q2',
        waited: const Duration(hours: 2),
      ),
    );
    desk.say(dispute, 'Mình đã gửi 3 ảnh', role: 'provider');
    desk.add(
      DeskThread(
        't3',
        owner: 'Studio Mây',
        waited: const Duration(minutes: 40),
        holder: 'u9',
        holderName: 'Minh',
      ),
    );
  }

  testWidgets('three tabs; who waits, why and how long, in the order of the '
      'server', (tester) async {
    final semantics = tester.ensureSemantics();
    addThree();
    await pump(tester);
    expect(w.shield.holders, 1);
    expect(find.text('Chờ trả lời · 3'), findsOneWidget);
    expect(find.text('Của tôi'), findsOneWidget);
    expect(find.text('Đã đóng'), findsOneWidget);

    expect(inRow('t1', 'Nguyễn Thanh Hà'), findsOneWidget);
    expect(inRow('t1', 'Mình muốn đổi ngày chụp'), findsOneWidget);
    expect(inRow('t1', 'Trợ giúp · khách'), findsOneWidget);
    expect(inRow('t1', 'Chờ 14 giờ'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Quá hạn, đã chờ 14 giờ')), findsOne);
    expect(inRow('t2', 'Khiếu nại #K7Q2'), findsOneWidget);
    expect(inRow('t2', 'Khiếu nại · thợ'), findsOneWidget);
    expect(inRow('t2', '2 giờ'), findsOneWidget);
    expect(inRow('t3', 'Trợ giúp · Đã có người nhận'), findsOneWidget);
    expect(inRow('t3', '40 phút'), findsOneWidget);
    final tops = [
      for (final id in ['t1', 't2', 't3']) tester.getTopLeft(row(id)).dy,
    ];
    expect(tops, [...tops]..sort());
    expect(tester.getSize(row('t3')).height, greaterThanOrEqualTo(48));
    semantics.dispose();
  });

  testWidgets('each tab has its own list and its own empty text', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('Không còn ai chờ'), findsOneWidget);
    expect(find.text('Chờ trả lời · 0'), findsOneWidget);

    desk.add(DeskThread('mine', holder: 'u1', awaiting: false));
    await tester.tap(find.text('Của tôi'));
    await FakeStaffWorld.settle(tester);
    expect(row('mine'), findsOneWidget);
    expect(inRow('mine', 'Trợ giúp · Bạn đang xử lý'), findsOneWidget);
    // It does not wait for staff: the time of the last message, not a wait.
    expect(inRow('mine', '13:05'), findsOneWidget);

    await tester.tap(find.text('Đã đóng'));
    await FakeStaffWorld.settle(tester);
    expect(row('mine'), findsNothing);
    expect(find.text('Chưa có hội thoại nào đã đóng'), findsOneWidget);
  });

  testWidgets('sales ask for help threads only', (tester) async {
    setWorld(role: 'sales');
    addThree();
    await pump(tester);
    expect(row('t1'), findsOneWidget);
    expect(row('t2'), findsNothing);
    for (final r in w.api.requests.where(
      (r) => '${r.method} ${r.url.path}' == _list,
    )) {
      expect(r.url.queryParameters['kind'], 'help');
    }
  });

  testWidgets('the next page loads at the end; a refresh keeps both', (
    tester,
  ) async {
    desk.pageSize = 12;
    for (var i = 0; i < 20; i++) {
      desk.add(DeskThread('t$i'));
    }
    await pump(tester);
    expect(reads(), 1);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await FakeStaffWorld.settle(tester);
    expect(reads(), 2);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await FakeStaffWorld.settle(tester);
    expect(row('t19'), findsOneWidget);

    await w.pass(tester, staffInboxRefreshEvery);
    expect(reads(), 4);
    expect(row('t19'), findsOneWidget);
  });

  testWidgets('a next page that fails has a button', (tester) async {
    desk.pageSize = 12;
    for (var i = 0; i < 20; i++) {
      desk.add(DeskThread('t$i'));
    }
    await pump(tester);
    desk.offline = true;
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await FakeStaffWorld.settle(tester);
    expect(find.text('Mất mạng. Có mạng lại mới xử lý được.'), findsOneWidget);
    desk.offline = false;
    // The banner took some of the height.
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tải tiếp'));
    await FakeStaffWorld.settle(tester);
    expect(find.text('Mất mạng. Có mạng lại mới xử lý được.'), findsNothing);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await FakeStaffWorld.settle(tester);
    expect(row('t19'), findsOneWidget);
  });

  testWidgets('reads again every 30 seconds, not in the background', (
    tester,
  ) async {
    addThree();
    await pump(tester);
    expect(reads(), 1);
    await w.pass(tester, const Duration(seconds: 20));
    expect(reads(), 1);
    desk.threads.removeAt(0);
    await w.pass(tester, const Duration(seconds: 10));
    expect(reads(), 2);
    expect(row('t1'), findsNothing);
    expect(find.text('Chờ trả lời · 2'), findsOneWidget);

    for (final s in const [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await w.pass(tester, const Duration(minutes: 2));
    expect(reads(), 2);
    for (final s in const [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await FakeStaffWorld.settle(tester);
    expect(reads(), 3);
  });

  testWidgets('opens a thread, rests under it, and reads on return', (
    tester,
  ) async {
    addThree();
    await pump(tester);
    await tester.tap(row('t1'));
    await FakeStaffWorld.settle(tester);
    expect(find.text('thread t1'), findsOneWidget);
    await w.pass(tester, const Duration(minutes: 1));
    expect(reads(), 1);
    desk.threads.first.awaiting = false;
    await tester.tap(find.byType(BackButton));
    await FakeStaffWorld.settle(tester);
    await FakeStaffWorld.settle(tester);
    expect(row('t1'), findsNothing);
  });

  testWidgets('offline keeps the list under a banner; without one, a retry', (
    tester,
  ) async {
    addThree();
    desk.offline = true;
    await pump(tester);
    expect(find.byKey(const Key('error-retry')), findsOneWidget);
    desk.offline = false;
    await tester.tap(find.byKey(const Key('error-retry')));
    await FakeStaffWorld.settle(tester);
    expect(row('t1'), findsOneWidget);
    desk.offline = true;
    await w.pass(tester, staffInboxRefreshEvery);
    expect(find.text('Mất mạng. Có mạng lại mới xử lý được.'), findsOneWidget);
    expect(row('t1'), findsOneWidget);
  });

  testWidgets('a refused session locks and takes the names away', (
    tester,
  ) async {
    addThree();
    await pump(tester);
    desk.answer('GET', 'threads', 403, 'mfa_required');
    await w.pass(tester, staffInboxRefreshEvery);
    expect(find.byKey(const Key('staff-locked')), findsOneWidget);
    expect(find.text('Nguyễn Thanh Hà'), findsNothing);
  });

  testWidgets('fits a 200 % text scale on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addThree();
    await pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    expect(inRow('t1', 'Chờ 14 giờ'), findsOneWidget);
  });
}
