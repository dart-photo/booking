// test/features/staff/staff_a11y_test.dart
//
// Every S23 screen with work in it: 200 % text on the smallest phone, tap
// targets, contrast in both themes, and what a screen reader says of overdue
// work.
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/features/staff/awards/staff_award_review_screen.dart';
import 'package:photobooking/features/staff/disputes/staff_dispute_screen.dart';
import 'package:photobooking/features/staff/disputes/staff_disputes_screen.dart';
import 'package:photobooking/features/staff/inbox/staff_inbox_screen.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_screen.dart';
import 'package:photobooking/features/staff/payouts/staff_payout_screen.dart';
import 'package:photobooking/features/staff/payouts/staff_payouts_screen.dart';
import 'package:photobooking/features/staff/refunds/staff_refund_screen.dart';
import 'package:photobooking/features/staff/refunds/staff_refunds_screen.dart';
import 'package:photobooking/features/staff/reports/staff_report_screen.dart';
import 'package:photobooking/features/staff/reports/staff_reports_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/staff_home_screen.dart';
import 'package:photobooking/features/staff/staff_lock_screen.dart';
import 'package:photobooking/features/staff/verifications/staff_verifications_screen.dart';

import '../../support/staff_app.dart';
import '../../support/staff_desks.dart';
import '../../support/staff_money_fixtures.dart';
import '../../support/staff_world.dart';

/// A screen, and the taps that lead to one of its states.
typedef _Scene = ({
  String name,
  Type screen,
  String path,
  List<Finder> taps,
  void Function(StaffDesks desks)? prepare,
});

_Scene _scene(
  Type screen,
  String path, {
  String? state,
  List<Finder> taps = const [],
  void Function(StaffDesks desks)? prepare,
}) => (
  name: state == null ? '$screen' : '$screen, $state',
  screen: screen,
  path: '$staffHomePath$path',
  taps: taps,
  prepare: prepare,
);

Finder _key(String key) => find.byKey(Key(key));

final _reportKey = Uri.encodeComponent(StaffDesks.reportKey);
final _more = _key('staff-thread-more');

final _scenes = <_Scene>[
  _scene(StaffLockScreen, '', prepare: (d) => d.world.stepUp = true),
  _scene(StaffHomeScreen, ''),
  _scene(StaffInboxScreen, '/inbox'),
  _scene(StaffThreadScreen, '/inbox/t1', state: 'unclaimed'),
  _scene(
    StaffThreadScreen,
    '/inbox/t1',
    state: 'mine',
    taps: [find.text('Nhận xử lý')],
  ),
  _scene(
    StaffThreadScreen,
    '/inbox/t1',
    state: 'notes',
    taps: [_more, find.textContaining('Ghi chú nội bộ')],
  ),
  _scene(
    StaffThreadScreen,
    '/inbox/t1',
    state: 'closing',
    taps: [find.text('Nhận xử lý'), _more, find.text('Đóng hội thoại')],
  ),
  _scene(
    StaffThreadScreen,
    '/inbox/t1',
    state: 'reply not sent',
    prepare: (d) {
      d.support
        ..threads.first.holder = d.world.uid
        ..answer('POST', 'threads/t1/reply', 503, 'unavailable');
    },
    taps: [_key('staff-reply-send')],
  ),
  _scene(
    StaffThreadScreen,
    '/inbox/t1',
    state: 'offline',
    prepare: (d) => d.support.offline = true,
  ),
  _scene(StaffReportsScreen, '/reports'),
  _scene(StaffReportScreen, '/reports/$_reportKey'),
  _scene(
    StaffReportScreen,
    '/reports/$_reportKey',
    state: 'acting',
    taps: [_key('report-act'), _key('report-action-takedownD7')],
  ),
  _scene(StaffAwardReviewScreen, '/awards'),
  _scene(
    StaffAwardReviewScreen,
    '/awards',
    state: 'rejecting',
    taps: [find.text('Từ chối')],
  ),
  _scene(
    StaffAwardReviewScreen,
    '/awards',
    state: 'offline',
    prepare: (d) => d.awards.offline = true,
  ),
  _scene(StaffDisputesScreen, '/disputes'),
  _scene(
    StaffDisputesScreen,
    '/disputes',
    state: 'offline',
    prepare: (d) => d.disputes.offline = true,
  ),
  _scene(StaffDisputeScreen, '/disputes/${StaffDesks.disputeId}'),
  _scene(
    StaffDisputeScreen,
    '/disputes/${StaffDesks.disputeId}',
    state: 'offline',
    prepare: (d) => d.disputes.offline = true,
  ),
  _scene(StaffPayoutsScreen, '/payouts'),
  _scene(
    StaffPayoutsScreen,
    '/payouts',
    state: 'more pages',
    prepare: (d) =>
        d.world.api.routes['GET /v1/staff/payouts'] = (_) =>
            (200, pageJson([payoutRowJson('p1')], next: 'c2')),
  ),
  _scene(StaffPayoutScreen, '/payouts/${StaffDesks.payoutId}'),
  _scene(
    StaffPayoutScreen,
    '/payouts/${StaffDesks.payoutId}',
    state: 'holding',
    taps: [_key('staff-hold')],
  ),
  _scene(StaffRefundsScreen, '/refunds'),
  _scene(StaffRefundScreen, '/refunds/${StaffDesks.refundId}'),
  _scene(StaffVerificationsScreen, '/verifications'),
];

void main() {
  Future<void> open(
    WidgetTester tester,
    _Scene scene, {
    required Size size,
    double textScale = 1,
    Brightness brightness = Brightness.dark,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final w = FakeStaffWorld(role: 'admin');
    final desks = StaffDesks(w);
    scene.prepare?.call(desks);
    await pumpStaffApp(
      tester,
      w,
      scene.path,
      textScale: textScale,
      brightness: brightness,
    );
    final reply = _key('staff-reply-field');
    if (reply.evaluate().isNotEmpty) {
      await tester.enterText(reply, 'Được, còn 3 ngày.');
      await tester.pump();
    }
    for (final finder in scene.taps) {
      await tester.ensureVisible(finder);
      await tester.pump();
      await tester.tap(finder);
      await FakeStaffWorld.settle(tester);
    }
    expect(find.byType(scene.screen), findsOneWidget);
  }

  /// What scrolls on the page or sheet on top.
  ScrollPosition? scrolls(WidgetTester tester) => [
    for (final s in tester.stateList<ScrollableState>(find.byType(Scrollable)))
      if (s.position.axis == Axis.vertical && s.position.maxScrollExtent > 0)
        s.position,
  ].lastOrNull;

  for (final scene in _scenes) {
    testWidgets('${scene.name}: 200 % text fits a 320×568 phone', (
      tester,
    ) async {
      await open(tester, scene, size: const Size(320, 568), textScale: 2);
      expect(tester.takeException(), isNull);
      final position = scrolls(tester);
      while (position != null && position.pixels < position.maxScrollExtent) {
        position.jumpTo(
          math.min(
            position.pixels + position.viewportDimension,
            position.maxScrollExtent,
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      }
    });

    for (final brightness in Brightness.values) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('${scene.name}: tap targets and contrast, '
            '${brightness.name}, text × $textScale', (tester) async {
          final semantics = tester.ensureSemantics();
          await open(
            tester,
            scene,
            // So tall that nothing is cut off, which the guidelines would
            // measure as a smaller target.
            size: const Size(360, 4000),
            textScale: textScale,
            brightness: brightness,
          );
          expect(tester.takeException(), isNull);
          expect(scrolls(tester), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
          semantics.dispose();
        });
      }
    }
  }

  group('a screen reader hears "Quá hạn"', () {
    for (final (path, row) in [
      ('', 'staff-queue-inbox'),
      ('/inbox', 'staff-thread-t1'),
      ('/reports', null),
      ('/disputes', 'staff-dispute-${StaffDesks.disputeId}'),
      ('/payouts', 'staff-payout-${StaffDesks.payoutId}'),
      ('/refunds', 'staff-refund-${StaffDesks.refundId}'),
      ('/verifications', 'staff-verification-${StaffDesks.verificationId}'),
    ]) {
      for (final textScale in [1.0, 2.0]) {
        testWidgets('on ${path.isEmpty ? 'S23.09' : path}, '
            'text × $textScale', (tester) async {
          final semantics = tester.ensureSemantics();
          final w = FakeStaffWorld(role: 'admin');
          StaffDesks(w);
          await pumpStaffApp(
            tester,
            w,
            '$staffHomePath$path',
            textScale: textScale,
          );
          final finder = row == null
              ? find.byKey(const ValueKey(StaffDesks.reportKey))
              : _key(row);
          // Part of the row itself, not a node of its own to be found.
          expect(
            tester.getSemantics(finder).getSemanticsData().label.toLowerCase(),
            contains('quá hạn'),
          );
          semantics.dispose();
        });
      }
    }
  });
}
