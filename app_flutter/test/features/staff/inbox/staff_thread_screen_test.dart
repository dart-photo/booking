import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';

import '../../../support/screen_host.dart';
import '../../../support/staff_support_world.dart';
import '../../../support/staff_world.dart';

const _offline = 'Mất mạng. Có mạng lại mới xử lý được.';
const _read = 'GET /v1/staff/support/threads/t1';

void main() {
  late FakeStaffWorld w;
  late FakeSupportDesk desk;

  void setWorld({String role = 'support'}) {
    w = FakeStaffWorld(role: role);
    desk = FakeSupportDesk(w);
  }

  setUp(setWorld);

  /// The thread `t1`, with one question of the customer.
  DeskThread serve({
    String? holder,
    String? holderName,
    bool open = true,
    String kind = 'help',
  }) {
    final t = desk.add(
      DeskThread(
        't1',
        kind: kind,
        disputeId: kind == 'dispute' ? '01JDISPUTEXXXXXXXXXXXXK7Q2' : null,
        holder: holder,
        holderName: holderName,
        open: open,
      ),
    );
    desk.say(t, 'Đổi ngày được không?');
    return t;
  }

  Future<void> pump(
    WidgetTester tester, {
    String? draft,
    double textScale = 1,
  }) async {
    final router = GoRouter(
      initialLocation: '$staffHomePath/inbox/t1',
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile')),
        ),
        GoRoute(
          path: '$staffHomePath/inbox/:id',
          builder: (_, s) => StaffGate(
            queue: StaffQueue.inbox,
            builder: (_) => StaffThreadScreen(
              threadId: s.pathParameters['id']!,
              draft: draft,
            ),
          ),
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

  final claim = find.text('Nhận xử lý');
  final field = find.byKey(const Key('staff-reply-field'));
  final send = find.byKey(const Key('staff-reply-send'));
  final messages = find.byKey(const Key('staff-messages'));
  bool canSend(WidgetTester tester) =>
      tester.widget<IconButton>(send).onPressed != null;
  AppButton button(WidgetTester tester, String label) =>
      tester.widget<AppButton>(find.widgetWithText(AppButton, label));
  int reads() => w.api.calls.where((c) => c == _read).length;

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await FakeStaffWorld.settle(tester);
  }

  Future<void> menu(WidgetTester tester, String entry) async {
    await tap(tester, find.byKey(const Key('staff-thread-more')));
    await tap(tester, find.text(entry));
  }

  Future<void> answer(WidgetTester tester, String text) async {
    await tester.enterText(field, text);
    await tester.pump();
    await tap(tester, send);
  }

  group('taking', () {
    testWidgets('nobody has it: take it, then answer as Hỗ trợ', (
      tester,
    ) async {
      final t = serve();
      await pump(tester);
      expect(w.shield.holders, 1);
      expect(find.text('Trợ giúp · khách'), findsOneWidget);
      expect(find.text('Nguyễn Thanh Hà'), findsOneWidget);
      expect(field, findsNothing);
      await tap(tester, claim);
      expect(FakeSupportDesk.bodyOf(desk.posts('assign').single), {
        'assigneeId': 'u1',
        'expectedAssigneeId': null,
      });
      expect(claim, findsNothing);
      expect(find.text('Bạn đang xử lý'), findsOneWidget);
      expect(find.text('Trả lời với tên Hỗ trợ…'), findsOneWidget);
      // No tap needed before typing.
      expect(tester.widget<TextField>(field).focusNode!.hasFocus, isTrue);

      await answer(tester, ' Được, còn 3 ngày. ');
      expect(find.text('Được, còn 3 ngày.'), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'^Gửi với tên Hỗ trợ · \d\d:\d\d$')),
        findsOneWidget,
      );
      expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      // What the customer gets says nothing about who wrote it.
      final body = FakeSupportDesk.bodyOf(desk.posts('reply').single);
      expect(body.keys, unorderedEquals(['messageId', 'body']));
      expect(body['body'], 'Được, còn 3 ngày.');
      expect(t.messages.last['senderName'], 'Hỗ trợ');
      expect(
        find.descendant(of: messages, matching: find.textContaining('Ngọc')),
        findsNothing,
      );
    });

    testWidgets('a colleague was first: their name, read only', (tester) async {
      final t = serve();
      await pump(tester);
      t
        ..holder = 'u9'
        ..holderName = 'Minh';
      await tap(tester, claim);
      expect(find.text('Minh vừa nhận hội thoại này'), findsOneWidget);
      expect(claim, findsNothing);
      expect(field, findsNothing);
      expect(t.holder, 'u9');
    });

    testWidgets('a lost race stays read only while the thread cannot be read', (
      tester,
    ) async {
      serve();
      await pump(tester);
      desk
        ..answer('POST', 'threads/t1/assign', 409, 'conflict')
        ..answer('GET', 'threads/t1', 500, 'internal');
      await tap(tester, claim);
      expect(
        find.text('Đồng nghiệp khác vừa nhận hội thoại này'),
        findsOneWidget,
      );
      expect(claim, findsNothing);
    });

    for (final role in ['support', 'admin']) {
      testWidgets('held by a colleague, $role only reads', (tester) async {
        setWorld(role: role);
        serve(holder: 'u9', holderName: 'Minh');
        await pump(tester);
        expect(
          find.text('Minh đang xử lý hội thoại này. Bạn chỉ xem được.'),
          findsOneWidget,
        );
        expect(field, findsNothing);
        expect(claim, findsNothing);
        await tap(tester, find.byKey(const Key('staff-thread-more')));
        expect(find.text('Nhả hội thoại'), findsNothing);
        expect(find.text('Đóng hội thoại'), findsNothing);
        await tap(tester, find.text('Ghi chú nội bộ'));
        expect(find.byKey(const Key('staff-notes')), findsOneWidget);
        expect(find.byKey(const Key('staff-note-field')), findsNothing);
      });
    }

    testWidgets('an answer lost on the way: read first, then the button', (
      tester,
    ) async {
      serve();
      await pump(tester);
      desk.offline = true;
      await tap(tester, claim);
      expect(find.text(_offline), findsOneWidget);
      expect(button(tester, 'Nhận xử lý').onPressed, isNull);
      desk.offline = false;
      await w.pass(tester, staffThreadRefreshEvery);
      expect(find.text(_offline), findsNothing);
      expect(button(tester, 'Nhận xử lý').onPressed, isNotNull);

      desk.loseAnswer = true;
      await tap(tester, claim);
      // It went through: the read that follows says so.
      expect(find.text('Bạn đang xử lý'), findsOneWidget);
      // The first one never left the phone.
      expect(desk.posts('assign'), hasLength(2));
    });

    testWidgets('releasing expects to be the holder', (tester) async {
      final t = serve(holder: 'u1', holderName: 'Ngọc Anh');
      await pump(tester);
      await menu(tester, 'Nhả hội thoại');
      expect(FakeSupportDesk.bodyOf(desk.posts('assign').single), {
        'assigneeId': null,
        'expectedAssigneeId': 'u1',
      });
      expect(t.holder, isNull);
      expect(claim, findsOneWidget);
    });
  });

  group('replying', () {
    testWidgets('a failed reply keeps its text and is sent again as the same '
        'message', (tester) async {
      final t = serve(holder: 'u1');
      await pump(tester);
      desk.answer('POST', 'threads/t1/reply', 429, 'resource_exhausted');
      await answer(tester, 'Chào Hà');
      expect(find.text('Chào Hà'), findsOneWidget);
      expect(find.text('Chưa gửi được'), findsOneWidget);
      expect(find.text('Thử lại sau ít phút'), findsOneWidget);
      final again = find.widgetWithText(AppButton, 'Gửi lại');
      expect(tester.getSize(again).height, greaterThanOrEqualTo(48));
      await tap(tester, again);
      expect(find.text('Chưa gửi được'), findsOneWidget);

      final [first, second] = desk.posts('reply');
      expect(second.body, first.body);
      final id = FakeSupportDesk.bodyOf(first)['messageId'];
      expect(ulidTime(id as String), isNotNull);
      expect(first.headers['idempotency-key'], id);
      expect(second.headers['idempotency-key'], id);
      expect(t.messages, hasLength(1));
    });

    testWidgets('a reply whose answer was lost shows once and needs no '
        'retry', (tester) async {
      final t = serve(holder: 'u1');
      await pump(tester);
      desk.loseAnswer = true;
      await answer(tester, 'Chào Hà');
      expect(find.text('Chào Hà'), findsOneWidget);
      expect(find.text('Gửi lại'), findsNothing);
      expect(find.text(_offline), findsNothing);
      expect(t.messages, hasLength(2));
    });

    testWidgets('offline: typing goes on, sending is off, retry works', (
      tester,
    ) async {
      final t = serve(holder: 'u1');
      await pump(tester);
      desk.offline = true;
      await answer(tester, 'Một');
      expect(find.text(_offline), findsOneWidget);
      await tester.enterText(field, 'Hai');
      await tester.pump();
      expect(canSend(tester), isFalse);
      desk.offline = false;
      await tap(tester, find.text('Gửi lại'));
      expect(find.text(_offline), findsNothing);
      expect(canSend(tester), isTrue);
      expect(find.text('Hai'), findsOneWidget);
      expect(
        [for (final m in t.messages) m['body']],
        ['Đổi ngày được không?', 'Một'],
      );
    });

    testWidgets('1 to 1000 characters as the reader sees them', (tester) async {
      serve(holder: 'u1');
      await pump(tester);
      expect(canSend(tester), isFalse);
      for (final (text, ok) in [
        ('  \n ', false),
        ('a', true),
        ('👨‍👩‍👧' * 1000, true),
        ('a' * 1001, false),
      ]) {
        await tester.enterText(field, text);
        await tester.pump();
        expect(canSend(tester), ok, reason: '${text.length}');
      }
      expect(find.text('1001/1000'), findsOneWidget);
    });

    testWidgets('a dispute that closed meanwhile: closed, no reply box', (
      tester,
    ) async {
      final t = serve(holder: 'u1', kind: 'dispute');
      await pump(tester);
      expect(find.text('Khiếu nại #K7Q2'), findsOneWidget);
      expect(find.text('Nguyễn Thanh Hà · khách'), findsOneWidget);
      t.open = false;
      await answer(tester, 'Gửi thêm ảnh nhé');
      expect(field, findsNothing);
      expect(find.text('Hội thoại đã đóng'), findsWidgets);
      expect(find.text('Gửi thêm ảnh nhé'), findsOneWidget);
      expect(find.text('Gửi lại'), findsNothing);
    });

    testWidgets('a closed help thread says that a reply opens it again', (
      tester,
    ) async {
      final t = serve(open: false);
      await pump(tester);
      expect(
        find.text('Hội thoại đã đóng. Trả lời sẽ mở lại.'),
        findsOneWidget,
      );
      expect(claim, findsNothing);
      await answer(tester, 'Mình kiểm tra lại nhé');
      expect(t.open, isTrue);
      expect(claim, findsOneWidget);
    });

    testWidgets('a draft waits in the reply box', (tester) async {
      serve(holder: 'u1');
      await pump(tester, draft: 'Bạn gửi thêm bằng chứng nhé');
      expect(find.text('Bạn gửi thêm bằng chứng nhé'), findsOneWidget);
      expect(desk.posts('reply'), isEmpty);
      expect(canSend(tester), isTrue);
    });
  });

  group('reading', () {
    testWidgets('every 10 seconds only what is new, not in the background', (
      tester,
    ) async {
      final t = serve(holder: 'u1');
      await pump(tester);
      expect(reads(), 1);
      desk.say(t, 'Còn đó không?');
      await w.pass(tester, staffThreadRefreshEvery);
      expect(reads(), 2);
      expect(
        w.api.requests.last.url.queryParameters['since'],
        t.messages.first['createdAt'],
      );
      expect(find.text('Còn đó không?'), findsOneWidget);
      expect(find.text('Đổi ngày được không?'), findsOneWidget);

      for (final s in const [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await w.pass(tester, const Duration(minutes: 1));
      expect(reads(), 2);
      for (var i = 0; i < 60; i++) {
        desk.say(t, 'tin $i');
      }
      for (final s in const [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await FakeStaffWorld.settle(tester);
      // More than one answer holds: read on until the newest.
      expect(find.text('tin 59'), findsOneWidget);
      expect(reads(), 4);
    });

    testWidgets('says so when older messages are not shown', (tester) async {
      final t = serve(holder: 'u1');
      for (var i = 0; i < 60; i++) {
        desk.say(t, 'tin $i');
      }
      await pump(tester);
      expect(find.text('tin 59'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Chỉ hiện 50 tin gần nhất'),
        400,
        scrollable: find.descendant(
          of: messages,
          matching: find.byType(Scrollable),
        ),
      );
    });

    testWidgets('a thread this role may not read shows nothing of it', (
      tester,
    ) async {
      serve();
      await pump(tester);
      desk.answer('GET', 'threads/t1', 403, 'staff_forbidden');
      await w.pass(tester, staffThreadRefreshEvery);
      expect(find.text('Bạn không có quyền làm việc này.'), findsOneWidget);
      expect(find.text('Đổi ngày được không?'), findsNothing);
      expect(find.text('Nguyễn Thanh Hà'), findsNothing);
    });

    testWidgets('a refused session locks and closes the notes', (tester) async {
      final t = serve();
      desk.note(t, 'Khách hay gọi buổi tối');
      await pump(tester);
      await menu(tester, 'Ghi chú nội bộ · 1');
      expect(find.text('Khách hay gọi buổi tối'), findsOneWidget);
      desk.answer('GET', 'threads/t1', 403, 'mfa_required');
      await w.pass(tester, staffThreadRefreshEvery);
      expect(find.byKey(const Key('staff-locked')), findsOneWidget);
      expect(find.text('Khách hay gọi buổi tối'), findsNothing);
      expect(find.text('Đổi ngày được không?'), findsNothing);
    });
  });

  group('notes', () {
    final noteField = find.byKey(const Key('staff-note-field'));

    testWidgets('live in their own sheet, never among the messages', (
      tester,
    ) async {
      final t = serve(holder: 'u1');
      desk.note(t, 'Khách hay gọi buổi tối');
      await pump(tester);
      expect(find.text('Khách hay gọi buổi tối'), findsNothing);
      await menu(tester, 'Ghi chú nội bộ · 1');
      expect(find.text('Khách không thấy'), findsOneWidget);
      expect(find.text('Khách hay gọi buổi tối'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('staff-note-t1-n0')),
          matching: find.text('Ngọc Anh · 14:05'),
        ),
        findsOneWidget,
      );

      await tester.enterText(noteField, 'Đã gọi thợ');
      await tester.pump();
      await tap(tester, find.text('Lưu ghi chú'));
      expect(tester.widget<TextField>(noteField).controller!.text, isEmpty);
      expect(find.text('Đã gọi thợ'), findsOneWidget);
      expect(
        find.descendant(of: messages, matching: find.text('Đã gọi thợ')),
        findsNothing,
      );
      expect(desk.posts('reply'), isEmpty);
      expect(t.messages, hasLength(1));
      expect(t.notes, hasLength(2));
    });

    testWidgets('a failed note keeps its text and its id', (tester) async {
      final t = serve(holder: 'u1');
      await pump(tester);
      await menu(tester, 'Ghi chú nội bộ');
      desk.answer('POST', 'threads/t1/notes', 429, 'resource_exhausted');
      await tester.enterText(noteField, 'Đã gọi thợ');
      await tester.pump();
      await tap(tester, find.text('Lưu ghi chú'));
      expect(find.text('Thử lại sau ít phút'), findsOneWidget);
      expect(
        tester.widget<TextField>(noteField).controller!.text,
        'Đã gọi thợ',
      );
      await tap(tester, find.text('Lưu ghi chú'));
      final [first, second] = desk.posts('notes');
      expect(second.body, first.body);
      expect(
        second.headers['idempotency-key'],
        FakeSupportDesk.bodyOf(first)['id'],
      );
      // Another text is another note.
      await tester.enterText(noteField, 'Đã gọi khách');
      await tester.pump();
      await tap(tester, find.text('Lưu ghi chú'));
      expect(
        FakeSupportDesk.bodyOf(desk.posts('notes').last)['id'],
        isNot(FakeSupportDesk.bodyOf(first)['id']),
      );
      expect(t.notes, isEmpty);
    });

    testWidgets('a note whose answer was lost is there once', (tester) async {
      final t = serve(holder: 'u1');
      await pump(tester);
      await menu(tester, 'Ghi chú nội bộ');
      desk.loseAnswer = true;
      await tester.enterText(noteField, 'Đã gọi thợ');
      await tester.pump();
      await tap(tester, find.text('Lưu ghi chú'));
      expect(tester.widget<TextField>(noteField).controller!.text, isEmpty);
      expect(find.text('Đã gọi thợ'), findsOneWidget);
      expect(t.notes, hasLength(1));
    });
  });

  group('closing', () {
    final confirm = find.byKey(const Key('staff-close-confirm'));
    bool canClose(WidgetTester tester) =>
        tester.widget<AppButton>(confirm).onPressed != null;

    testWidgets('needs a reason of 5 characters and leaves a closed thread', (
      tester,
    ) async {
      final t = serve(holder: 'u1');
      await pump(tester);
      await menu(tester, 'Đóng hội thoại');
      expect(find.text('Lý do (chỉ nhân viên thấy)'), findsOneWidget);
      expect(canClose(tester), isFalse);
      await tester.enterText(find.byType(TextField).last, ' Đã xong việc ');
      await tester.pump();
      await tap(tester, confirm);
      expect(FakeSupportDesk.bodyOf(desk.posts('close').single), {
        'reason': 'Đã xong việc',
      });
      expect(t.open, isFalse);
      expect(confirm, findsNothing);
      expect(
        find.text('Hội thoại đã đóng. Trả lời sẽ mở lại.'),
        findsOneWidget,
      );
    });

    testWidgets('offline: the reason stays, read first, then the button', (
      tester,
    ) async {
      serve(holder: 'u1');
      await pump(tester);
      await menu(tester, 'Đóng hội thoại');
      await tester.enterText(find.byType(TextField).last, 'Đã xong việc');
      await tester.pump();
      desk.offline = true;
      await tap(tester, confirm);
      expect(canClose(tester), isFalse);
      expect(find.text(_offline), findsWidgets);
      expect(find.text('Đã xong việc'), findsOneWidget);
      desk.offline = false;
      await w.pass(tester, staffThreadRefreshEvery);
      expect(canClose(tester), isTrue);

      desk.loseAnswer = true;
      await tap(tester, confirm);
      expect(confirm, findsNothing);
      // The first one never left the phone.
      expect(desk.posts('close'), hasLength(2));
    });

    testWidgets('a dispute closes with its result, not here', (tester) async {
      serve(holder: 'u1', kind: 'dispute');
      await pump(tester);
      await tap(tester, find.byKey(const Key('staff-thread-more')));
      expect(find.text('Nhả hội thoại'), findsOneWidget);
      expect(find.text('Đóng hội thoại'), findsNothing);
    });
  });

  for (final held in [true, false]) {
    testWidgets('fits a 200 % text scale on a small phone, '
        '${held ? 'mine' : 'unclaimed'}', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final t = serve(holder: held ? 'u1' : null);
      desk.note(t, 'Khách hay gọi buổi tối');
      await pump(tester, textScale: 2);
      expect(tester.takeException(), isNull);
      if (held) {
        // The keyboard, and a long reply.
        tester.view.viewInsets = const FakeViewPadding(bottom: 250);
        await tester.enterText(field, 'Chào bạn, mình xem rồi nhé.\n' * 8);
        await FakeStaffWorld.settle(tester);
        expect(tester.takeException(), isNull);
        expect(tester.getSize(messages).height, greaterThan(40));
        expect(canSend(tester), isTrue);
        tester.view.viewInsets = FakeViewPadding.zero;
        await FakeStaffWorld.settle(tester);
      }
      await menu(tester, 'Ghi chú nội bộ · 1');
      expect(tester.takeException(), isNull);
    });
  }
}
