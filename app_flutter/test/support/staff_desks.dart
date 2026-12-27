// test/support/staff_desks.dart
import 'staff_award_world.dart';
import 'staff_dispute_world.dart';
import 'staff_money_fixtures.dart';
import 'staff_reports.dart';
import 'staff_support_world.dart';
import 'staff_world.dart';

/// Every S23 queue with work in it, overdue work first. The server side does
/// not look at the role: whatever a role may not see, the app itself must not
/// ask for.
class StaffDesks {
  StaffDesks(this.world)
    : support = FakeSupportDesk(world),
      disputes = FakeDisputeDesk(world),
      awards = FakeAwardDesk(world) {
    _overview();
    _support();
    _reports();
    disputes
      ..add(disputeDetail(disputeRow(disputeId, ageHours: 80, overdue: true)))
      ..add(disputeRow('d3xxa1b2', awaitingStaff: true, providerSilent: true));
    awards
      ..add(awardJson(awardId, approvedCount: 2))
      ..add(awardJson('a2'));
    _money();
    _verifications();
  }

  final FakeStaffWorld world;
  final FakeSupportDesk support;
  final FakeDisputeDesk disputes;
  final FakeAwardDesk awards;

  static const helpThread = 't1';
  static const disputeThread = 't2';
  static const customer = 'Nguyễn Thanh Hà';
  static const question = 'Đổi ngày được không?';
  static const internalNote = 'Khách hay gọi buổi tối';
  static const reportKey = 'message:c1~m1';
  static const disputeId = 'd2xxk7q2';
  static const awardId = 'a1';
  static const payoutId = 'p1';
  static const refundId = 'r1';
  static const verificationId = 'v1';

  void _overview() => world.cards = [
    for (final id in const [
      'support_awaiting',
      'reports_open',
      'disputes_open',
      'awards_pending',
      'payouts_waiting',
      'refunds_failed',
      'verifications_identity',
      'verifications_business',
    ])
      world.card(id, open: 12, late: 3, waited: const Duration(hours: 80)),
  ];

  void _support() {
    final help = support.add(
      DeskThread(helpThread, waited: const Duration(hours: 14)),
    );
    support
      ..say(help, question)
      ..note(help, internalNote);
    final dispute = support.add(
      DeskThread(disputeThread, kind: 'dispute', disputeId: disputeId),
    );
    support.say(dispute, 'Ảnh giao thiếu.');
  }

  void _reports() {
    const other = 'job:j1';
    final rows = [
      reportRowJson(
        reportKey,
        reporters: 3,
        topReason: 'scam',
        priority: true,
        overdue: true,
        openSince: '2026-12-26T05:05:00.000Z',
        excerpt: 'Chuyển khoản trước 50% nhé',
      ),
      reportRowJson(other, name: 'Cần thợ chụp kỷ yếu 40 người'),
    ];
    final decided = <String>{};
    const root = '/v1/staff/reports';
    world.api.routes['GET $root'] = (r) => (
      200,
      pageJson(
        r.url.queryParameters['tab'] == 'open'
            ? [
                for (final row in rows)
                  if (!decided.contains(row['targetKey'])) row,
              ]
            : [reportRowJson('post:old', handled: true)],
      ),
    );
    for (final row in rows) {
      final key = row['targetKey']! as String;
      final path = '$root/${Uri.encodeComponent(key)}';
      world.api.routes.addAll({
        'GET $path': (_) =>
            (200, reportDetailJson(row, owner: reportOwnerJson())),
        'GET $path/context': (_) => (
          200,
          {
            'items': [
              for (final reported in [false, true])
                {
                  'id': reported ? 'm1' : 'm0',
                  'senderId': 'o1',
                  'senderName': 'Quang Studio',
                  'type': 'text',
                  'body': reported ? 'Chuyển khoản trước 50% nhé' : 'Chào bạn',
                  'createdAt': '2026-12-26T05:00:00.000Z',
                  'reported': reported,
                  'deleted': false,
                },
            ],
          },
        ),
        'POST $path/decide': (_) {
          decided.add(key);
          return (200, reportDecisionJson(key));
        },
      });
    }
  }

  void _money() {
    var held = false;
    world.api.routes.addAll({
      'GET /v1/staff/payouts': (r) => (
        200,
        pageJson([
          payoutRowJson(payoutId, createdAt: '2026-12-25T04:05:00.000Z'),
        ]),
      ),
      'GET /v1/staff/payouts/counts': (_) =>
          (200, {'needsApproval': 2, 'onHold': 1, 'failed': 1}),
      'GET /v1/staff/payouts/$payoutId': (_) => (
        200,
        payoutDetailJson(payoutId, status: held ? 'on_hold' : 'needs_approval'),
      ),
      'POST /v1/staff/payouts/$payoutId/hold': (_) {
        held = true;
        return (200, {'id': payoutId, 'status': 'on_hold'});
      },
      'GET /v1/staff/refunds': (_) => (
        200,
        pageJson([
          refundRowJson(
            refundId,
            createdAt: '2026-12-25T07:05:00.000Z',
            failureReason: 'account_rejected',
          ),
        ]),
      ),
      'GET /v1/staff/refunds/counts': (_) =>
          (200, {'failed': 2, 'stale': 1, 'awaitingAccount': 1, 'longHold': 7}),
      'GET /v1/staff/refunds/$refundId': (_) =>
          (200, refundDetailJson(refundId)),
    });
  }

  void _verifications() => world.api.routes.addAll({
    'GET /v1/staff/verifications': (_) => (
      200,
      pageJson([
        verificationRowJson(
          verificationId,
          submittedAt: '2026-12-24T03:05:00.000Z',
          flags: ['late'],
          lateHours: 52,
        ),
        verificationRowJson('v2', name: 'Studio Mây'),
      ]),
    ),
    'GET /v1/staff/verifications/counts': (_) =>
        (200, {'identity': 2, 'business': 0}),
  });
}
