import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/staff_home_screen.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

import '../../support/screen_host.dart';
import '../../support/staff_world.dart';

void main() {
  late FakeStaffWorld w;
  late GoRouter router;

  setUp(() => w = FakeStaffWorld());

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    router = GoRouter(
      initialLocation: '/profile',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile')),
        ),
        GoRoute(
          path: staffHomePath,
          builder: (_, _) => StaffGate(builder: (_) => const StaffHomeScreen()),
          routes: [
            GoRoute(
              path: ':queue',
              builder: (_, s) =>
                  Scaffold(body: Text('queue ${s.pathParameters['queue']}')),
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
    router.go(staffHomePath);
    await FakeStaffWorld.settle(tester);
  }

  void lifecycle(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);
  void toBackground(WidgetTester tester) => lifecycle(tester, const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);
  void toForeground(WidgetTester tester) => lifecycle(tester, const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  Finder row(String queue) => find.byKey(Key('staff-queue-$queue'));
  Finder inRow(String queue, String text) =>
      find.descendant(of: row(queue), matching: find.text(text));
  void serveInbox(int open) => w.cards = [
    w.card(
      'support_awaiting',
      open: open,
      late: 1,
      waited: const Duration(hours: 14),
    ),
  ];
  void goOffline() =>
      w.api.routes[FakeStaffWorld.queuesCall] = (_) =>
          throw http.ClientException('down');

  testWidgets('who, how long, and the queues with overdue work first', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    w.cards = [
      w.card('awards_pending', open: 5, waited: const Duration(days: 3)),
      w.card('payouts_waiting', open: 8, late: 8),
      w.card('reports_open', error: true),
      w.card(
        'support_awaiting',
        open: 3,
        late: 1,
        waited: const Duration(hours: 14),
      ),
    ];
    await pump(tester);
    expect(find.byType(StaffScaffold), findsOneWidget);
    expect(w.shield.holders, 1);
    expect(find.text('Ngọc Anh'), findsOneWidget);
    expect(find.text('Hỗ trợ · đăng nhập còn 11 giờ'), findsOneWidget);
    expect(find.text('Cập nhật lúc 14:05'), findsOneWidget);
    expect(
      find.text('Chi trả, thuế và cấu hình làm trên dashboard.'),
      findsOneWidget,
    );

    expect(inRow('inbox', 'Lâu nhất chờ 14 giờ'), findsOneWidget);
    expect(inRow('inbox', '1 quá hạn'), findsOneWidget);
    expect(inRow('inbox', '3'), findsOneWidget);
    expect(inRow('awards', 'Lâu nhất chờ 3 ngày'), findsOneWidget);
    expect(inRow('reports', 'Chưa tải được'), findsOneWidget);
    expect(inRow('reports', '0'), findsNothing);
    expect(row('payouts'), findsNothing, reason: 'not for support');
    expect(
      tester.getTopLeft(row('inbox')).dy,
      lessThan(tester.getTopLeft(row('awards')).dy),
    );
    expect(tester.getSize(row('inbox')).height, greaterThanOrEqualTo(48));
    expect(
      tester.getSemantics(row('inbox')),
      isSemantics(
        label: 'Hộp thư, 3 việc đang chờ, 1 quá hạn, Lâu nhất chờ 14 giờ',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(row('reports')),
      isSemantics(label: 'Báo cáo, Chưa tải được', isButton: true),
    );
    semantics.dispose();
  });

  testWidgets('overdue work is told in hours even after days', (tester) async {
    w.cards = [
      w.card(
        'disputes_open',
        open: 1,
        late: 1,
        waited: const Duration(days: 4),
      ),
    ];
    await pump(tester);
    expect(inRow('disputes', 'Lâu nhất chờ 96 giờ'), findsOneWidget);
  });

  testWidgets('nothing waits: says so, and the queues still open', (
    tester,
  ) async {
    w.cards = [w.card('support_awaiting')];
    await pump(tester);
    expect(find.text('Không còn việc nào đang chờ'), findsOneWidget);
    await tester.ensureVisible(row('inbox'));
    await tester.tap(row('inbox'));
    await FakeStaffWorld.settle(tester);
    expect(find.text('queue inbox'), findsOneWidget);
  });

  testWidgets('a queue that could not be counted is not "nothing waits"', (
    tester,
  ) async {
    w.cards = [w.card('support_awaiting', error: true)];
    await pump(tester);
    expect(find.text('Không còn việc nào đang chờ'), findsNothing);
  });

  testWidgets('reads again every 60 seconds while open', (tester) async {
    serveInbox(3);
    await pump(tester);
    expect(w.queueReads, 1);
    serveInbox(4);
    await w.pass(tester, const Duration(seconds: 50));
    expect(w.queueReads, 1);
    await w.pass(tester, const Duration(seconds: 10));
    expect(w.queueReads, 2);
    expect(inRow('inbox', '4'), findsOneWidget);
    expect(find.text('Cập nhật lúc 14:06'), findsOneWidget);
    await w.pass(tester, const Duration(seconds: 60));
    expect(w.queueReads, 3);
  });

  testWidgets('no reads in the background; at once on return after a minute', (
    tester,
  ) async {
    serveInbox(3);
    await pump(tester);
    toBackground(tester);
    await w.pass(tester, const Duration(minutes: 10));
    expect(w.queueReads, 1);
    toForeground(tester);
    await FakeStaffWorld.settle(tester);
    expect(w.queueReads, 2);

    // Back within the minute: only when it is over.
    toBackground(tester);
    await w.pass(tester, const Duration(seconds: 30));
    toForeground(tester);
    await FakeStaffWorld.settle(tester);
    expect(w.queueReads, 2);
    await w.pass(tester, const Duration(seconds: 30));
    expect(w.queueReads, 3);
  });

  testWidgets('no reads under another screen; at once when it closes', (
    tester,
  ) async {
    serveInbox(3);
    await pump(tester);
    await tester.tap(row('inbox'));
    await FakeStaffWorld.settle(tester);
    expect(find.text('queue inbox'), findsOneWidget);
    await w.pass(tester, const Duration(minutes: 5));
    expect(w.queueReads, 1);
    router.pop();
    await FakeStaffWorld.settle(tester);
    expect(w.queueReads, 2);
    await w.pass(tester, const Duration(seconds: 60));
    expect(w.queueReads, 3);
  });

  testWidgets('leaving stops the reads and drops the numbers', (tester) async {
    serveInbox(3);
    await pump(tester);
    router.go('/profile');
    await FakeStaffWorld.settle(tester);
    await w.pass(tester, const Duration(minutes: 5));
    expect(w.queueReads, 1);
    expect(w.shield.holders, 0);
    router.go(staffHomePath);
    await tester.pump();
    expect(row('inbox'), findsNothing);
    await FakeStaffWorld.settle(tester);
    expect(w.queueReads, 2);
  });

  testWidgets('pull to refresh', (tester) async {
    serveInbox(3);
    await pump(tester);
    serveInbox(2);
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await FakeStaffWorld.settle(tester);
    await FakeStaffWorld.settle(tester);
    expect(w.queueReads, 2);
    expect(inRow('inbox', '2'), findsOneWidget);
  });

  testWidgets('offline keeps the numbers and their time, then recovers', (
    tester,
  ) async {
    serveInbox(3);
    await pump(tester);
    final ok = w.api.routes[FakeStaffWorld.queuesCall]!;
    goOffline();
    await w.pass(tester, const Duration(seconds: 60));
    expect(w.queueReads, 2);
    expect(find.byType(OfflineBanner), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(inRow('inbox', '3'), findsOneWidget);
    expect(find.text('Cập nhật lúc 14:05'), findsOneWidget);

    w.api.routes[FakeStaffWorld.queuesCall] = ok;
    await w.pass(tester, const Duration(seconds: 60));
    expect(find.byType(OfflineBanner), findsNothing);
    expect(find.text('Cập nhật lúc 14:07'), findsOneWidget);
  });

  testWidgets('offline from the start: retry', (tester) async {
    serveInbox(3);
    final ok = w.api.routes[FakeStaffWorld.queuesCall]!;
    goOffline();
    await pump(tester);
    expect(row('inbox'), findsNothing);
    w.api.routes[FakeStaffWorld.queuesCall] = ok;
    await tester.tap(find.byKey(const Key('error-retry')));
    await FakeStaffWorld.settle(tester);
    expect(inRow('inbox', '3'), findsOneWidget);
  });

  testWidgets('a refused session locks and stops the reads', (tester) async {
    serveInbox(3);
    await pump(tester);
    w.api.routes[FakeStaffWorld.queuesCall] = (_) =>
        (403, {'code': 'mfa_required', 'message': 'x', 'requestId': 'r'});
    await w.pass(tester, const Duration(seconds: 60));
    expect(find.byKey(const Key('staff-locked')), findsOneWidget);
    expect(row('inbox'), findsNothing);
    await w.pass(tester, const Duration(minutes: 5));
    expect(w.queueReads, 2);
  });

  testWidgets('fits a 200 % text scale on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    w.cards = [
      w.card(
        'support_awaiting',
        open: 128,
        late: 112,
        waited: const Duration(hours: 140),
      ),
    ];
    await pump(tester, textScale: 2);
    await tester.scrollUntilVisible(row('inbox'), 100);
    expect(tester.takeException(), isNull);
    expect(inRow('inbox', '112 quá hạn'), findsOneWidget);
  });
}
