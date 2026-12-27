import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/features/staff/reports/staff_report_screen.dart';
import 'package:photobooking/features/staff/reports/staff_reports_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/dashboard_only_card.dart';
import 'package:photobooking/features/staff/widgets/ephemeral_image.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';

import '../../../data/http/mock_api.dart';
import '../../../support/screen_host.dart';
import '../../../support/staff_reports.dart';
import '../../../support/staff_world.dart';

const _listCall = 'GET /v1/staff/reports';
const _message = 'message:c1~m1';

String _path(String key) => '/v1/staff/reports/${Uri.encodeComponent(key)}';

void main() {
  late FakeStaffWorld w;
  late GoRouter router;
  late List<Map<String, Object?>> open;

  setUp(() {
    w = FakeStaffWorld()..cards = [];
    w.cards = [w.card('reports_open', open: 7)];
    open = [
      reportRowJson(
        _message,
        reporters: 3,
        topReason: 'scam',
        priority: true,
        overdue: true,
        openSince: '2026-12-26T05:05:00.000Z',
        excerpt: 'Chuyển khoản trước 50% nhé',
      ),
      reportRowJson('job:j1', name: 'Cần thợ chụp kỷ yếu 40 người'),
    ];
    w.api.routes[_listCall] = (r) => (
      200,
      {
        'items': r.url.queryParameters['tab'] == 'open'
            ? open
            : [reportRowJson('post:old', handled: true)],
        'next': null,
      },
    );
  });

  void serve(
    Map<String, Object?> row, {
    Map<String, Object?>? owner,
    bool noOwner = false,
    Map<String, Object?>? current,
  }) => w.api.routes['GET ${_path(row['targetKey']! as String)}'] = (_) => (
    200,
    reportDetailJson(
      row,
      owner: noOwner ? null : owner ?? reportOwnerJson(),
      current: current,
    ),
  );

  Future<void> pump(
    WidgetTester tester, {
    String? key,
    double textScale = 1,
  }) async {
    router = GoRouter(
      initialLocation: staffHomePath,
      routes: [
        GoRoute(
          path: '/profile',
          builder: (_, _) => const Scaffold(body: Text('profile')),
        ),
        GoRoute(
          path: staffHomePath,
          builder: (_, _) => const Scaffold(body: Text('home')),
          routes: [
            GoRoute(
              path: 'reports',
              builder: (_, _) =>
                  StaffGate(builder: (_) => const StaffReportsScreen()),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, s) => StaffGate(
                    builder: (_) =>
                        StaffReportScreen(targetKey: s.pathParameters['id']!),
                  ),
                ),
              ],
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
    router.go(key == null ? staffReportsPath : staffReportPath(key));
    await FakeStaffWorld.settle(tester);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await FakeStaffWorld.settle(tester);
  }

  int calls(String call) => w.api.calls.where((c) => c == call).length;
  Finder row(String key) => find.byKey(ValueKey(key));
  Finder inRow(String key, String text) =>
      find.descendant(of: row(key), matching: find.text(text));
  final dismiss = find.byKey(const Key('report-dismiss'));
  final act = find.byKey(const Key('report-act'));
  final go = find.byKey(const Key('report-act-go'));
  final context = find.byKey(const Key('report-context'));
  final error = find.byKey(const Key('report-act-error'));
  Finder action(String name) => find.byKey(Key('report-action-$name'));
  Finder reason(String name) => find.byKey(Key('report-reason-$name'));
  bool enabled(WidgetTester tester, Finder f) =>
      tester.widget<AppButton>(f).onPressed != null;
  Iterable<http.Request> decisions() =>
      w.api.requests.where((r) => r.url.path.endsWith('/decide'));

  /// Answers every decision for [key] with [answer].
  void onDecide(String key, MockHandler answer) =>
      w.api.routes['POST ${_path(key)}/decide'] = answer;

  /// [name] is null for "Bỏ qua".
  Future<void> fill(WidgetTester tester, String? name) async {
    await tap(tester, name == null ? dismiss : act);
    if (name != null) await tap(tester, action(name));
    await tester.enterText(find.byType(TextField), 'Vi phạm rõ ràng');
    await tester.pump();
  }

  group('list', () {
    testWidgets('one row per content, in the server\'s order', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);
      expect(find.text('Đang mở · 7'), findsOneWidget);
      expect(inRow(_message, 'Tin nhắn của Quang Studio'), findsOneWidget);
      expect(inRow(_message, 'Chuyển khoản trước 50% nhé'), findsOneWidget);
      expect(inRow(_message, '3 người báo · Lừa đảo'), findsOneWidget);
      expect(inRow(_message, 'Chờ 26 giờ'), findsOneWidget);
      expect(inRow('job:j1', 'Việc đăng'), findsOneWidget);
      expect(inRow('job:j1', '1 người báo · Spam'), findsOneWidget);
      expect(inRow('job:j1', '40 phút'), findsOneWidget);
      expect(
        tester.getTopLeft(row(_message)).dy,
        lessThan(tester.getTopLeft(row('job:j1')).dy),
      );
      expect(
        tester.getSemantics(row(_message)),
        isSemantics(isButton: true, hasTapAction: true),
      );
      expect(w.shield.holders, 1);
      semantics.dispose();
    });

    testWidgets('the handled tab says when', (tester) async {
      await pump(tester);
      await tap(tester, find.text('Đã xử lý'));
      expect(inRow('post:old', 'Xử lý 27/12'), findsOneWidget);
      expect(find.byType(OverdueLabel), findsNothing);
    });

    testWidgets('empty, and no number when it could not be counted', (
      tester,
    ) async {
      open = [];
      w.cards = [w.card('reports_open', error: true)];
      await pump(tester);
      expect(find.text('Đang mở'), findsOneWidget);
      expect(find.text('Không có báo cáo nào đang mở'), findsOneWidget);
    });

    testWidgets('offline after a load keeps the rows under the banner', (
      tester,
    ) async {
      await pump(tester);
      w.api.routes[_listCall] = (_) => throw http.ClientException('down');
      await tester.drag(row(_message), const Offset(0, 400));
      await FakeStaffWorld.settle(tester);
      expect(row(_message), findsOneWidget);
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a role that is gone empties the screen', (tester) async {
      await pump(tester);
      w.role = null;
      w.api.routes[_listCall] = (_) => (403, apiError('staff_forbidden'));
      await tester.drag(row(_message), const Offset(0, 400));
      await FakeStaffWorld.settle(tester);
      expect(find.text('profile'), findsOneWidget);
      expect(row(_message), findsNothing);
    });
  });

  group('detail', () {
    testWidgets('content, owner and reporters', (tester) async {
      serve(open.first);
      await pump(tester);
      await tap(tester, row(_message));
      expect(find.text('Tin nhắn bị báo'), findsOneWidget);
      expect(find.text('Chuyển khoản trước 50% nhé'), findsOneWidget);
      expect(
        find.text('Quang Studio · Báo lần đầu 26/12 12:05'),
        findsOneWidget,
      );
      expect(find.text('Quang Studio · tạo 3 ngày trước'), findsOneWidget);
      expect(find.text('Chưa xác minh'), findsOneWidget);
      expect(find.text('2 lần'), findsOneWidget);
      expect(find.text('3 người báo'), findsOneWidget);
      expect(find.text('Lừa đảo · tài khoản mới'), findsOneWidget);
      expect(find.text('Đòi chuyển khoản trước'), findsOneWidget);
      expect(find.text('Khác'), findsOneWidget, reason: 'an unknown code');
      expect(dismiss, findsOneWidget);
      expect(act, findsOneWidget);
    });

    testWidgets('surrounding messages load on the tap only, once', (
      tester,
    ) async {
      final contextCall = 'GET ${_path(_message)}/context';
      Map<String, Object?> message(String id, String type, String body) => {
        'id': id,
        'senderId': 'o1',
        'senderName': 'Quang Studio',
        'type': type,
        'body': body,
        'createdAt': '2026-12-26T05:00:00.000Z',
        'deleted': false,
        'reported': id == 'm1',
      };
      w.api.routes[contextCall] = (_) => (
        200,
        {
          'targetKey': _message,
          'chatId': 'c1',
          'messageId': 'm1',
          'items': [
            message('m0', 'image', 'https://files.test/a.jpg'),
            message('m1', 'text', 'Tin này'),
          ],
        },
      );
      serve(open.first);
      await pump(tester, key: _message);
      expect(calls(contextCall), 0);

      await tap(tester, context);
      expect(calls(contextCall), 1);
      expect(find.text('Tin này'), findsOneWidget);
      expect(find.text('Đã gửi ảnh'), findsOneWidget);
      expect(find.textContaining('files.test'), findsNothing);
      expect(context, findsNothing);

      // Turning the phone or a refresh asks for nothing more.
      tester.view.physicalSize = const Size(2400, 1200);
      addTearDown(tester.view.reset);
      await FakeStaffWorld.settle(tester);
      await tester.drag(find.byType(ListView), const Offset(0, 400));
      await FakeStaffWorld.settle(tester);
      expect(calls('GET ${_path(_message)}'), 2);
      expect(calls(contextCall), 1);
      expect(find.text('5 tin trước và sau'), findsOneWidget);
    });

    testWidgets('only a message has surrounding messages', (tester) async {
      serve(open.last);
      await pump(tester, key: 'job:j1');
      expect(act, findsOneWidget);
      expect(context, findsNothing);
    });

    testWidgets('a photo is shown from memory only, and what changed', (
      tester,
    ) async {
      serve(
        reportRowJson('post:p1', excerpt: 'Cũ', imageUrl: 'https://a.test/1'),
        current: {
          'deleted': false,
          'name': null,
          'excerpt': 'Mới',
          'imageUrl': 'https://a.test/1',
        },
      );
      await pump(tester, key: 'post:p1');
      expect(find.byType(EphemeralImage), findsOneWidget);
      expect(find.byType(NetworkPhoto), findsNothing);
      expect(find.text('Cũ'), findsOneWidget);
      expect(find.text('Nội dung hiện tại'), findsOneWidget);
      expect(find.text('Mới'), findsOneWidget);
    });

    testWidgets('an event: dismiss only, the rest on the dashboard', (
      tester,
    ) async {
      serve(reportRowJson('event:e1', name: 'Phiên chợ'));
      await pump(tester, key: 'event:e1');
      expect(dismiss, findsOneWidget);
      expect(act, findsNothing);
      expect(find.byType(DashboardOnlyCard), findsOneWidget);
      expect(find.text('Gỡ sự kiện làm trên dashboard.'), findsOneWidget);
    });

    testWidgets('an unknown kind: no button', (tester) async {
      serve(reportRowJson('story:s1'));
      await pump(tester, key: 'story:s1');
      expect(find.byType(DashboardOnlyCard), findsOneWidget);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('handled: the decision, no button', (tester) async {
      serve(reportRowJson('post:old', handled: true));
      await pump(tester, key: 'post:old');
      expect(find.text('Đã xử lý lúc 27/12 10:00'), findsOneWidget);
      expect(find.text('Đã nhắc chủ bài.'), findsOneWidget);
      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('gone: says so and goes back to the list', (tester) async {
      await pump(tester, key: 'post:none');
      expect(find.text('Vừa được xử lý'), findsOneWidget);
      await tap(tester, find.text('Về danh sách'));
      expect(row(_message), findsOneWidget);
    });
  });

  group('decide', () {
    testWidgets('dismiss: a reason, a button that is not red', (tester) async {
      serve(open.last);
      onDecide('job:j1', (_) => (200, reportDecisionJson('job:j1')));
      await pump(tester, key: 'job:j1');
      await tap(tester, dismiss);
      expect(find.byType(AppOptionTile), findsNothing);
      expect(find.text('Lý do khoá'), findsNothing);
      expect(
        find.descendant(of: go, matching: find.byType(CtaSurface)),
        findsOneWidget,
      );
      expect(enabled(tester, go), isFalse);
      await tester.enterText(find.byType(TextField), '  bốn ');
      await tester.pump();
      expect(enabled(tester, go), isFalse);
      await tester.enterText(find.byType(TextField), ' Không vi phạm ');
      await tester.pump();
      await tap(tester, go);
      expect(jsonDecode(decisions().single.body), {
        'action': 'dismiss',
        'note': 'Không vi phạm',
      });
      expect(find.text('Đã bỏ qua báo cáo'), findsOneWidget);
    });

    testWidgets('the red button names the choice; the lock reason follows '
        'the reports; no choice locks for good', (tester) async {
      serve(open.first);
      onDecide(_message, (_) => (200, reportDecisionJson(_message)));
      await pump(tester, key: _message);
      await tap(tester, act);
      expect(find.text('Xử lý vi phạm của Quang Studio'), findsOneWidget);
      expect(find.byType(AppOptionTile), findsNWidgets(3));
      expect(tester.widget<AppButton>(go).label, 'Gỡ nội dung');
      expect(find.text('Lý do khoá'), findsNothing);
      expect(find.textContaining('hẳn'), findsNothing);
      expect(find.textContaining('vĩnh viễn'), findsNothing);

      await tap(tester, action('takedownD7'));
      expect(tester.widget<AppButton>(go).label, 'Gỡ và khoá 7 ngày');
      expect(tester.widget<AppChip>(reason('scam')).selected, isTrue);
      await tap(tester, action('takedownD30'));
      expect(tester.widget<AppButton>(go).label, 'Gỡ và khoá 30 ngày');
      await tap(tester, reason('harassment'));
      await tester.enterText(find.byType(TextField), 'Vi phạm rõ ràng');
      await tester.pump();
      await tap(tester, go);
      expect(jsonDecode(decisions().single.body), {
        'action': 'takedown',
        'suspend': {'level': 'd30', 'reason': 'harassment'},
        'note': 'Vi phạm rõ ràng',
      });
    });

    testWidgets('a user is only locked, and an unmatched reason is asked for', (
      tester,
    ) async {
      serve(reportRowJson('user:u9', name: 'Quang', topReason: 'new_code'));
      await pump(tester, key: 'user:u9');
      await fill(tester, 'takedownD7');
      expect(action('takedown'), findsNothing);
      expect(tester.widget<AppButton>(go).label, 'Khoá 7 ngày');
      expect(enabled(tester, go), isFalse);
      await tap(tester, reason('fakeAccount'));
      expect(enabled(tester, go), isTrue);
    });

    testWidgets('then the next open report, then the list', (tester) async {
      serve(open.first);
      serve(open.last);
      onDecide(_message, (_) {
        open = [open.last];
        return (200, reportDecisionJson(_message));
      });
      onDecide('job:j1', (_) {
        open = [];
        return (200, reportDecisionJson('job:j1'));
      });
      await pump(tester);
      await tap(tester, row(_message));
      await fill(tester, 'takedownD7');
      await tap(tester, go);
      expect(find.text('Đã gỡ và khoá 7 ngày'), findsOneWidget);
      expect(find.text('Việc đăng bị báo'), findsOneWidget);
      expect(find.text('Tin nhắn bị báo'), findsNothing);

      await fill(tester, 'takedown');
      await tap(tester, go);
      expect(find.text('Không có báo cáo nào đang mở'), findsOneWidget);
      expect(find.byType(StaffReportScreen), findsNothing);
    });

    for (final (name, answer) in <(String, MockHandler)>[
      ('decided', (_) => (200, reportDecisionJson(_message, already: true))),
      ('conflict', (_) => (409, apiError('conflict'))),
      ('gone', (_) => (404, apiError('not_found'))),
    ]) {
      testWidgets('someone else was first ($name): says so, back to the list', (
        tester,
      ) async {
        serve(open.first);
        onDecide(_message, answer);
        await pump(tester, key: _message);
        await fill(tester, 'takedown');
        await tap(tester, go);
        expect(find.text('Vừa được xử lý'), findsOneWidget);
        expect(find.text('Đã gỡ nội dung'), findsNothing);
        expect(find.byType(StaffReportsScreen), findsOneWidget);
        expect(find.byType(StaffReportScreen), findsNothing);
        expect(decisions(), hasLength(1));
      });
    }

    testWidgets('a protected account: on the dashboard, nothing lost', (
      tester,
    ) async {
      serve(open.first);
      await pump(tester, key: _message);
      await fill(tester, 'takedownD7');
      for (final (status, body) in [
        (403, apiError('staff_forbidden')),
        (
          409,
          {
            ...apiError('conflict'),
            'details': {'reason': 'self'},
          },
        ),
        (
          409,
          {
            ...apiError('last_admin'),
            'details': {'reason': 'last_admin'},
          },
        ),
      ]) {
        onDecide(_message, (_) => (status, body));
        await tap(tester, go);
        expect(
          find.text('Tài khoản này xử lý trên dashboard'),
          findsOneWidget,
          reason: '$body',
        );
        expect(find.text('Vi phạm rõ ràng'), findsOneWidget);
      }
      // Without a lock the refusal is about the role.
      onDecide(_message, (_) => (403, apiError('staff_forbidden')));
      await tap(tester, action('takedown'));
      expect(error, findsNothing);
      await tap(tester, go);
      expect(find.text('Bạn không có quyền làm việc này.'), findsOneWidget);
    });

    testWidgets('an account locked for good is not "just handled"', (
      tester,
    ) async {
      serve(open.first, owner: reportOwnerJson(status: 'banned'));
      onDecide(_message, (_) => (409, apiError('conflict')));
      await pump(tester, key: _message);
      expect(find.text('Chưa xác minh · Đang bị khoá'), findsOneWidget);
      await fill(tester, 'takedownD7');
      await tap(tester, go);
      expect(find.text('Tài khoản này xử lý trên dashboard'), findsOneWidget);
    });

    testWidgets('offline: a retry keeps the key, a changed decision does not', (
      tester,
    ) async {
      serve(open.first);
      onDecide(_message, (_) => throw http.ClientException('down'));
      await pump(tester, key: _message);
      await fill(tester, 'takedown');
      await tap(tester, go);
      expect(error, findsOneWidget);
      expect(find.text('Vi phạm rõ ràng'), findsOneWidget);
      await tap(tester, go);
      await tap(tester, action('takedownD7'));
      await tap(tester, go);
      final keys = [for (final r in decisions()) r.headers['idempotency-key']];
      expect(keys, hasLength(3));
      expect(keys[0], isNotEmpty);
      expect(keys[1], keys[0]);
      expect(keys[2], isNot(keys[0]));

      // Behind the sheet: the banner, and no decision until it is back.
      await tap(tester, find.text('Huỷ'));
      expect(find.byType(OfflineBanner), findsOneWidget);
      expect(act, findsNothing);
      expect(dismiss, findsNothing);
      await tap(tester, find.byKey(const Key('report-retry')));
      expect(find.byType(OfflineBanner), findsNothing);
      expect(act, findsOneWidget);
    });

    testWidgets('too many requests: what was typed stays', (tester) async {
      serve(open.first);
      onDecide(_message, (_) => (429, apiError('resource_exhausted')));
      await pump(tester, key: _message);
      await fill(tester, null);
      await tap(tester, go);
      expect(find.text('Thử lại sau ít phút'), findsOneWidget);
      expect(find.text('Vi phạm rõ ràng'), findsOneWidget);
      expect(enabled(tester, go), isTrue);
    });

    testWidgets('a session that ended removes the sheet and the content', (
      tester,
    ) async {
      serve(open.first);
      onDecide(_message, (_) => (401, apiError('mfa_required')));
      await pump(tester, key: _message);
      await fill(tester, 'takedown');
      await tap(tester, go);
      expect(find.byKey(const Key('staff-locked')), findsOneWidget);
      expect(find.byKey(const Key('app-sheet')), findsNothing);
      expect(find.text('Chuyển khoản trước 50% nhé'), findsNothing);
    });
  });

  testWidgets('list, detail and sheet fit a 200 % text scale on a small '
      'phone', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    serve(open.first);
    await pump(tester, textScale: 2);
    expect(tester.takeException(), isNull);
    await tap(tester, row(_message));
    expect(tester.takeException(), isNull);
    await tap(tester, act);
    await tap(tester, action('takedownD7'));
    expect(tester.takeException(), isNull);
    expect(go, findsOneWidget);
  });
}
