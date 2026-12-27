import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';
import 'package:photobooking/features/staff/disputes/staff_dispute_screen.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/ephemeral_image.dart';

import '../../../support/screen_host.dart';
import '../../../support/staff_award_world.dart' show RecordingStaffFiles;
import '../../../support/staff_dispute_world.dart';
import '../../../support/staff_support_world.dart';
import '../../../support/staff_world.dart';

const _id = 'd2xxk7q2';

void main() {
  late FakeStaffWorld w;
  late FakeDisputeDesk desk;
  late FakeSupportDesk inbox;
  late RecordingStaffFiles files;

  setUp(() {
    w = FakeStaffWorld();
    desk = FakeDisputeDesk(w);
    inbox = FakeSupportDesk(w);
    files = RecordingStaffFiles();
  });

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    final router = GoRouter(
      initialLocation: '$staffHomePath/disputes/$_id',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile')),
        ),
        GoRoute(
          path: '$staffHomePath/disputes/:id',
          builder: (_, s) => StaffGate(
            queue: StaffQueue.disputes,
            builder: (_) =>
                StaffDisputeScreen(disputeId: s.pathParameters['id']!),
          ),
        ),
        GoRoute(
          path: '$staffHomePath/inbox/:id',
          builder: (_, s) => StaffGate(
            queue: StaffQueue.inbox,
            builder: (_) => StaffThreadScreen(
              threadId: s.pathParameters['id']!,
              draft: s.extra as String?,
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          ...w.overrides,
          staffFileRepositoryProvider.overrideWithValue(files),
        ],
        textScale: textScale,
      ),
    );
    await FakeStaffWorld.settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await FakeStaffWorld.settle(tester);
  }

  final talk = find.widgetWithText(AppButton, 'Trao đổi');
  final ask = find.widgetWithText(AppButton, 'Xin thêm bằng chứng');
  final field = find.byKey(const Key('staff-reply-field'));
  Finder evidence(int i) => find.byKey(Key('staff-evidence-$i'));

  testWidgets('shows the case and its money, and nothing that moves money', (
    tester,
  ) async {
    desk.add(disputeDetail(disputeRow(_id, providerSilent: true)));
    await pump(tester);
    expect(w.shield.holders, 1);
    expect(find.text('Khiếu nại #K7Q2'), findsOneWidget);
    expect(find.text('Chờ quyết định · 38 giờ'), findsOneWidget);
    expect(find.text('Thợ chưa phản hồi'), findsOneWidget);
    expect(find.text('Hoàng Vũ · Chụp gia đình'), findsOneWidget);
    expect(find.text('Khách báo: khác ảnh mẫu'), findsOneWidget);
    expect(find.text('Khách: Thanh Hà · Thợ: Hoàng Vũ'), findsOneWidget);
    expect(find.text('Chỉ có 18/40 ảnh, nhiều ảnh mờ.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Làm trên dashboard'), 200);
    expect(find.text('Mốc chụp'), findsOneWidget);
    expect(find.text('Đã chuyển cho thợ'), findsOneWidget);
    expect(find.text('Mốc giao ảnh'), findsOneWidget);
    expect(find.text('Tạm giữ vì khiếu nại'), findsOneWidget);
    expect(
      find.text('Thả, hoàn hoặc chia tiền cần xem đủ bằng chứng của hai bên.'),
      findsOneWidget,
    );
    expect(find.text('Kết quả'), findsNothing);
    expect(find.text('Đang chờ người thứ hai duyệt'), findsNothing);

    // Two buttons, and only reads left the phone.
    expect([
      for (final b in tester.widgetList<AppButton>(find.byType(AppButton)))
        b.label,
    ], unorderedEquals(['Xin thêm bằng chứng', 'Trao đổi']));
    expect(w.staffCalls.where((c) => !c.startsWith('GET ')), isEmpty);
    // What was booked is not shown, and the private chat is never asked for.
    expect(find.textContaining('Nhà riêng'), findsNothing);
    expect(w.api.calls.where((c) => c.contains('chat')), isEmpty);
  });

  testWidgets('evidence: no request before a tap, one per tap, gone when '
      'closed', (tester) async {
    desk.add(disputeDetail(disputeRow(_id)));
    await pump(tester);
    expect(evidence(1), findsOneWidget);
    expect(files.asked, isEmpty);
    expect(find.byType(EphemeralImage), findsNothing);

    await tap(tester, evidence(1));
    expect(files.asked, [(StaffFileKind.disputeEvidence, _id, 'e2')]);
    expect(find.byType(EphemeralImage), findsOneWidget);
    await tap(tester, find.byKey(const Key('staff-file-close')));
    expect(find.byType(EphemeralImage), findsNothing);
    await tap(tester, evidence(1));
    expect(files.asked, hasLength(2));
  });

  testWidgets('what the server leaves out has no section and no buttons', (
    tester,
  ) async {
    desk.add(
      disputeDetail(
        disputeRow(_id),
        summary: true,
        milestones: [
          {'index': null, 'amount': 90000, 'state': 'held'},
        ],
        alreadyRefunded: 20000,
      ),
    );
    await pump(tester);
    expect(find.text('Mô tả của khách'), findsNothing);
    expect(find.text('Bằng chứng'), findsNothing);
    expect(find.byType(AppButton), findsNothing);
    expect(find.byType(AppFooterBar), findsNothing);
    expect(find.text('Toàn bộ'), findsOneWidget);
    expect(find.text('Đang tạm giữ'), findsOneWidget);
    expect(find.text('Đã hoàn trước đó: 20.000₫'), findsOneWidget);
    expect(find.text('Làm trên dashboard'), findsOneWidget);
  });

  testWidgets('no evidence, no heading for it', (tester) async {
    desk.add(disputeDetail(disputeRow(_id), evidence: []));
    await pump(tester);
    expect(find.text('Bằng chứng'), findsNothing);
    expect(find.text('Mô tả của khách'), findsOneWidget);
  });

  testWidgets('a decision that waits for a second person', (tester) async {
    desk.add(disputeDetail(disputeRow(_id), pendingApprovalId: 'ap1'));
    await pump(tester);
    expect(find.text('Đang chờ người thứ hai duyệt'), findsOneWidget);
  });

  testWidgets('decided: the outcome, and no request for evidence in a closed '
      'thread', (tester) async {
    desk.add(
      disputeDetail(disputeRow(_id, open: false), outcome: disputeOutcomeJson),
    );
    await pump(tester);
    expect(find.text('Đã xử lý · 10:30'), findsOneWidget);
    expect(find.text('Chia: hoàn khách 40%'), findsOneWidget);
    expect(find.text('500.000₫'), findsOneWidget);
    expect(find.text('750.000₫'), findsOneWidget);
    expect(find.text('Thiếu ảnh so với gói'), findsOneWidget);
    expect(talk, findsOneWidget);
    expect(ask, findsNothing);
  });

  testWidgets('Trao đổi opens the thread without a draft', (tester) async {
    desk.add(disputeDetail(disputeRow(_id)));
    inbox.add(DeskThread('t1', kind: 'dispute', disputeId: _id));
    await pump(tester);
    await tap(tester, talk);
    final thread = tester.widget<StaffThreadScreen>(
      find.byType(StaffThreadScreen),
    );
    expect((thread.threadId, thread.draft), ('t1', null));

    // Back: the dispute is read again.
    final before = desk.reads('/$_id');
    await tap(tester, find.byKey(const Key('staff-back')));
    expect(desk.reads('/$_id'), before + 1);
  });

  testWidgets('asking for evidence: take the thread, the draft waits, and '
      'nothing is sent by itself', (tester) async {
    desk.add(disputeDetail(disputeRow(_id)));
    inbox.add(DeskThread('t1', kind: 'dispute', disputeId: _id));
    await pump(tester);
    await tap(tester, ask);
    expect(field, findsNothing);
    await tap(tester, find.text('Nhận xử lý'));
    final text = tester.widget<TextField>(field).controller!;
    expect(text.text, contains('cần thêm bằng chứng'));
    expect(inbox.posts('reply'), isEmpty);

    await tester.enterText(field, 'Gửi mình ảnh gốc nhé');
    await tester.pump();
    await tap(tester, find.byKey(const Key('staff-reply-send')));
    expect(
      FakeSupportDesk.bodyOf(inbox.posts('reply').single)['body'],
      'Gửi mình ảnh gốc nhé',
    );
  });

  testWidgets('offline: a retry first, then the case stays under a banner', (
    tester,
  ) async {
    desk
      ..add(disputeDetail(disputeRow(_id)))
      ..offline = true;
    await pump(tester);
    desk.offline = false;
    await tap(tester, find.byKey(const Key('error-retry')));
    expect(find.text('Hoàng Vũ · Chụp gia đình'), findsOneWidget);
    desk.offline = true;
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump(const Duration(seconds: 1));
    await FakeStaffWorld.settle(tester);
    expect(find.text('Mất mạng. Có mạng lại mới xử lý được.'), findsOneWidget);
    expect(find.text('Hoàng Vũ · Chụp gia đình'), findsOneWidget);
  });

  testWidgets('a refused session takes the case away', (tester) async {
    desk.add(disputeDetail(disputeRow(_id)));
    await pump(tester);
    desk.refuse = (403, 'mfa_required');
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pump(const Duration(seconds: 1));
    await FakeStaffWorld.settle(tester);
    expect(find.byKey(const Key('staff-locked')), findsOneWidget);
    expect(find.text('Hoàng Vũ · Chụp gia đình'), findsNothing);
  });

  testWidgets('fits a 200 % text scale on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    desk.add(
      disputeDetail(
        disputeRow(_id, ageHours: 80, overdue: true, providerSilent: true),
        pendingApprovalId: 'ap1',
      ),
    );
    await pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
