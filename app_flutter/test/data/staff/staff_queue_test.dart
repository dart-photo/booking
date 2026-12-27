import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_overview_repository.dart';
import 'package:photobooking/data/staff/staff_queue.dart';

import '../http/mock_api.dart';

final _now = DateTime.utc(2026, 12, 27, 7);
DateTime _ago(int hours) => _now.subtract(Duration(hours: hours));

/// Every card the server knows, one item each and equally old.
final _all = [
  for (final id in [
    'verifications_business',
    'verifications_identity',
    'refunds_failed',
    'payouts_waiting',
    'awards_pending',
    'disputes_open',
    'reports_open',
    'support_awaiting',
    'transfers_open',
    'money_approvals',
    'recruit_flags_new',
    'made_up_later',
  ])
    StaffQueueCard(id: id, open: 1, oldestAt: _ago(1)),
];

void main() {
  List<StaffQueueCount> rows(
    List<StaffQueueCard> cards, [
    BackOfficeRole role = BackOfficeRole.admin,
  ]) => staffQueueRows(cards, role, _now);
  List<StaffQueue> order(List<StaffQueueCard> cards) => [
    for (final r in rows(cards)) r.queue,
  ];

  const seen = {
    BackOfficeRole.admin: StaffQueue.values,
    BackOfficeRole.support: [
      StaffQueue.inbox,
      StaffQueue.reports,
      StaffQueue.disputes,
      StaffQueue.awards,
      StaffQueue.verifications,
    ],
    BackOfficeRole.sales: [StaffQueue.inbox],
    BackOfficeRole.finance: [StaffQueue.payouts, StaffQueue.refunds],
  };
  for (final MapEntry(key: role, value: queues) in seen.entries) {
    test('${role.name} sees its own queues only, whatever was sent', () {
      expect([for (final r in rows(_all, role)) r.queue], queues);
    });
  }

  test('overdue first, then the longest wait, then the fixed order', () {
    expect(
      order([
        StaffQueueCard(id: 'payouts_waiting', open: 1, oldestAt: _ago(5)),
        const StaffQueueCard(id: 'refunds_failed'),
        StaffQueueCard(id: 'awards_pending', open: 1, oldestAt: _ago(5)),
        StaffQueueCard(id: 'disputes_open', open: 1, oldestAt: _ago(70)),
        const StaffQueueCard(id: 'reports_open'),
        StaffQueueCard(
          id: 'support_awaiting',
          open: 3,
          late: 1,
          oldestAt: _ago(14),
        ),
        StaffQueueCard(
          id: 'verifications_identity',
          open: 9,
          late: 9,
          oldestAt: _ago(13),
        ),
      ]),
      [
        StaffQueue.inbox,
        StaffQueue.verifications,
        StaffQueue.disputes,
        StaffQueue.awards,
        StaffQueue.payouts,
        StaffQueue.reports,
        StaffQueue.refunds,
      ],
    );
  });

  test('the two verification cards make one row', () {
    final row = rows([
      StaffQueueCard(
        id: 'verifications_identity',
        open: 2,
        late: 1,
        oldestAt: _ago(3),
      ),
      StaffQueueCard(
        id: 'verifications_business',
        open: 1,
        late: 1,
        oldestAt: _ago(31),
      ),
    ]).single;
    expect((row.open, row.late, row.failed), (3, 2, false));
    expect(row.oldestAt, _ago(31));
  });

  test('a failed card fails its row but never hides known overdue work', () {
    for (final reversed in [false, true]) {
      final cards = [
        const StaffQueueCard(id: 'verifications_identity', failed: true),
        StaffQueueCard(
          id: 'verifications_business',
          open: 2,
          late: 1,
          oldestAt: _ago(40),
        ),
      ];
      final row = rows(reversed ? cards.reversed.toList() : cards).single;
      expect(row.failed, isTrue);
      expect((row.late, row.oldestAt), (1, _ago(40)));
    }
  });

  test('a queue without a card has no row', () {
    expect(rows(const []), isEmpty);
    expect(order([const StaffQueueCard(id: 'awards_pending')]), [
      StaffQueue.awards,
    ]);
  });

  test('an item from the future has waited nothing', () {
    final row = rows([
      StaffQueueCard(id: 'awards_pending', open: 1, oldestAt: _ago(-1)),
    ]).single;
    expect(row.oldestAt, _now);
  });

  group('GET /v1/staff/overview/queues', () {
    Map<String, Object?> card() => {
      'id': 'support_awaiting',
      'title': 'Hộp thư hỗ trợ',
      'icon': 'inbox',
      'href': '/staff/inbox',
      'open': 3,
      'late': 1,
      'oldestAt': '2026-12-26T17:00:00.000Z',
      'error': false,
    };
    Future<List<StaffQueueCard>> read(Object? body) =>
        HttpStaffOverviewRepository(
          MockApi({'GET /v1/staff/overview/queues': (_) => (200, body)}).api(),
        ).queues();

    test('reads the cards', () async {
      final c = (await read({
        'items': [card()],
      })).single;
      expect(
        (c.id, c.open, c.late, c.oldestAt, c.failed),
        ('support_awaiting', 3, 1, DateTime.utc(2026, 12, 26, 17), false),
      );
    });

    for (final (key, bad) in [
      ('id', null),
      ('open', '3'),
      ('open', 1.5),
      ('late', null),
      ('oldestAt', '2026-12-26T17:00:00'),
      ('error', null),
    ]) {
      test('refuses $key: $bad', () {
        expect(
          read({
            'items': [
              {...card(), key: bad},
            ],
          }),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              ApiException.malformed,
            ),
          ),
        );
      });
    }
  });
}
