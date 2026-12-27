import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/contact/external_launcher.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';
import 'package:photobooking/features/staff/awards/staff_award_review_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/ephemeral_image.dart';

import '../../../support/screen_host.dart';
import '../../../support/staff_award_world.dart';
import '../../../support/staff_world.dart';

void main() {
  late FakeStaffWorld w;
  late FakeAwardDesk desk;
  late RecordingStaffFiles files;
  late FakeExternalLauncher browser;

  setUp(() {
    w = FakeStaffWorld();
    desk = FakeAwardDesk(w);
    files = RecordingStaffFiles();
    browser = FakeExternalLauncher();
  });

  Future<void> pump(WidgetTester tester, {double textScale = 1}) async {
    final router = GoRouter(
      initialLocation: '$staffHomePath/awards',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile')),
        ),
        GoRoute(
          path: '$staffHomePath/awards',
          builder: (_, _) => StaffGate(
            queue: StaffQueue.awards,
            builder: (_) => const StaffAwardReviewScreen(),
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
          proofLinkLauncherProvider.overrideWithValue(browser),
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

  final approve = find.widgetWithText(AppButton, 'Duyệt');
  final needsInfo = find.widgetWithText(AppButton, 'Cần bổ sung');
  final reject = find.widgetWithText(AppButton, 'Từ chối');
  final send = find.byKey(const Key('staff-award-note-send'));
  final image = find.byKey(const Key('staff-award-file-0'));
  final link = find.byKey(const Key('staff-award-link-0'));
  const unseen = 'Bạn chưa mở minh chứng nào';

  void three() {
    for (final id in ['a1', 'a2', 'a3']) {
      desk.add(awardJson(id));
    }
  }

  testWidgets('shows what is claimed, by whom and with which proofs; no file '
      'is fetched by itself', (tester) async {
    three();
    await pump(tester);
    expect(w.shield.holders, 1);
    expect(find.text('1/3'), findsOneWidget);
    expect(find.text('Sony World a1 2025'), findsOneWidget);
    expect(
      find.text('Kiến trúc · Top / Chung kết · bài "Mái ngói Hội An"'),
      findsOneWidget,
    );
    expect(find.text('Hoàng Vũ'), findsOneWidget);
    expect(find.text('1 giải đã duyệt'), findsOneWidget);
    expect(find.text('2 tệp · 1 liên kết'), findsOneWidget);
    expect(find.text('worldphoto.org'), findsOneWidget);
    expect(find.text('Mở trên dashboard'), findsOneWidget);
    expect(files.asked, isEmpty);
    expect(find.byType(EphemeralImage), findsNothing);
  });

  testWidgets('an image opens full screen with one link per tap and leaves '
      'when closed', (tester) async {
    three();
    await pump(tester);
    await tap(tester, image);
    expect(files.asked, [(StaffFileKind.awardProof, 'a1', 'a1-f0')]);
    expect(find.byType(EphemeralImage), findsOneWidget);
    await tap(tester, find.byKey(const Key('staff-file-close')));
    expect(find.byType(EphemeralImage), findsNothing);

    // Seen: approving does not ask.
    await tap(tester, approve);
    expect(find.text(unseen), findsNothing);
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text('Đã duyệt giải'), findsOneWidget);
  });

  testWidgets('a link opens in the browser and counts as seen', (tester) async {
    three();
    await pump(tester);
    await tap(tester, link);
    expect(browser.opened, [Uri.parse('https://worldphoto.org/2025')]);
    await tap(tester, approve);
    expect(desk.reviews, hasLength(1));
  });

  testWidgets('a link that does not open says so and is not seen', (
    tester,
  ) async {
    browser = FakeExternalLauncher(failOpen: true);
    three();
    await pump(tester);
    await tap(tester, link);
    expect(find.text('Không mở được liên kết'), findsOneWidget);
    await tap(tester, approve);
    expect(find.text(unseen), findsOneWidget);
  });

  testWidgets('without an opened proof approving asks, once per award', (
    tester,
  ) async {
    three();
    await pump(tester);
    await tap(tester, approve);
    expect(find.text(unseen), findsOneWidget);
    expect(desk.reviews, isEmpty);
    await tap(tester, find.text('Xem lại'));
    expect(desk.reviews, isEmpty);

    await tap(tester, approve);
    desk.loseRequest = true;
    await tap(tester, find.text('Vẫn duyệt'));
    expect(desk.reviews, hasLength(1));
    expect(find.text('Chưa gửi được. Bạn thử lại nhé.'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    // Confirmed already.
    await tap(tester, approve);
    expect(find.text(unseen), findsNothing);
    expect(desk.reviews, hasLength(2));
    expect(find.text('2/3'), findsOneWidget);

    await tap(tester, approve);
    expect(find.text(unseen), findsOneWidget);
  });

  for (final (button, action, done) in [
    (needsInfo, 'needs_info', 'Đã yêu cầu bổ sung'),
    (reject, 'reject', 'Đã từ chối giải'),
  ]) {
    testWidgets('$action needs a reason the photographer reads', (
      tester,
    ) async {
      three();
      await pump(tester);
      await tap(tester, button);
      expect(find.text('Lý do gửi cho thợ'), findsOneWidget);
      expect(find.text('Lý do (chỉ nhân viên thấy)'), findsNothing);
      AppButton sendButton() => tester.widget<AppButton>(send);
      expect(sendButton().onPressed, isNull);
      await tester.enterText(find.byType(TextField), ' abcd ');
      await tester.pump();
      expect(sendButton().onPressed, isNull);
      await tester.enterText(find.byType(TextField), 'x' * 501);
      await tester.pump();
      expect(sendButton().onPressed, isNull);
      await tester.enterText(find.byType(TextField), ' Ảnh bị mờ ');
      await tester.pump();
      await tap(tester, send);
      expect(FakeAwardDesk.bodyOf(desk.reviews.single), {
        'action': action,
        'note': 'Ảnh bị mờ',
      });
      expect(find.byType(TextField), findsNothing);
      expect(find.text(done), findsOneWidget);
      expect(find.text('2/3'), findsOneWidget);
    });
  }

  testWidgets('a reason that was not sent stays in the sheet', (tester) async {
    three();
    await pump(tester);
    await tap(tester, reject);
    await tester.enterText(find.byType(TextField), 'Ảnh bị mờ');
    await tester.pump();
    desk.refuse = (429, 'resource_exhausted');
    await tap(tester, send);
    expect(find.text('Thử lại sau ít phút'), findsOneWidget);
    expect(find.text('Ảnh bị mờ'), findsOneWidget);
    desk.refuse = null;
    await tap(tester, send);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('2/3'), findsOneWidget);
  });

  testWidgets('a colleague was first, then an own award', (tester) async {
    three();
    await pump(tester);
    desk.awards['a1'] = awardJson('a1', status: 'approved', reviewedBy: 'u9');
    await tap(tester, link);
    await tap(tester, approve);
    expect(find.text('Vừa được xử lý'), findsOneWidget);
    expect(find.text('2/3'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await FakeStaffWorld.settle(tester);

    desk.refuse = (403, 'permission_denied');
    await tap(tester, link);
    await tap(tester, approve);
    expect(find.text('Bạn không thể duyệt giải của mình'), findsOneWidget);
    expect(find.text('3/3'), findsOneWidget);
  });

  testWidgets('an award that is approved already has no decision here', (
    tester,
  ) async {
    three();
    await pump(tester);
    desk.awards['a2'] = awardJson('a2', status: 'approved', reviewedBy: 'u9');
    await tap(tester, link);
    await tap(tester, approve);
    expect(find.text('Thu hồi làm trên dashboard'), findsOneWidget);
    expect(approve, findsNothing);
    expect(reject, findsNothing);
    await tap(tester, find.text('Tiếp'));
    expect(find.text('3/3'), findsOneWidget);
    expect(approve, findsOneWidget);
  });

  testWidgets('offline after a review: a banner; the next tap finds out', (
    tester,
  ) async {
    three();
    await pump(tester);
    await tap(tester, link);
    desk
      ..loseAnswer = true
      ..thenOffline = true;
    await tap(tester, approve);
    expect(find.text('Mất mạng. Có mạng lại mới xử lý được.'), findsOneWidget);
    expect(find.text('1/3'), findsOneWidget);
    desk.offline = false;
    await tap(tester, approve);
    expect(desk.reviews, hasLength(1));
    expect(find.text('2/3'), findsOneWidget);
    expect(find.text('Mất mạng. Có mạng lại mới xử lý được.'), findsNothing);
  });

  testWidgets('the third award says what it leads to', (tester) async {
    desk
      ..add(awardJson('a1', approvedCount: 2))
      ..add(awardJson('a2', approvedCount: 3));
    await pump(tester);
    expect(find.text('Giải thứ 3'), findsOneWidget);
    await tap(tester, link);
    await tap(tester, approve);
    expect(find.textContaining('Giải thứ'), findsNothing);
  });

  testWidgets('the end, and an empty queue', (tester) async {
    await pump(tester);
    expect(find.text('Không còn giải nào chờ duyệt'), findsOneWidget);
    expect(find.text('Nội bộ'), findsOneWidget);
    expect(approve, findsNothing);
  });

  testWidgets('a refused session locks', (tester) async {
    three();
    await pump(tester);
    await tap(tester, reject);
    await tester.enterText(find.byType(TextField), 'Ảnh bị mờ');
    await tester.pump();
    desk.refuse = (403, 'mfa_required');
    await tap(tester, send);
    expect(find.byKey(const Key('staff-locked')), findsOneWidget);
    expect(find.text('Ảnh bị mờ'), findsNothing);
  });

  testWidgets('fits a 200 % text scale on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    three();
    await pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await tap(tester, reject);
    expect(tester.takeException(), isNull);
  });
}
