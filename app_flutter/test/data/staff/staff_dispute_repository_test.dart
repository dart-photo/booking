import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/disputes/dispute.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_dispute.dart';
import 'package:photobooking/data/staff/staff_dispute_repository.dart';

import '../../support/staff_dispute_world.dart';
import '../http/mock_api.dart';

const _root = '/v1/staff/disputes';

void main() {
  late MockApi api;
  late HttpStaffDisputeRepository repo;

  setUp(() {
    api = MockApi();
    repo = HttpStaffDisputeRepository(api.api());
  });

  test('counts', () async {
    api.routes['GET $_root/counts'] = (_) =>
        (200, {'open': 5, 'overdue': 2, 'awaitingStaff': 1});
    expect(await repo.openCount(), 5);
  });

  test('a page of each tab', () async {
    api.routes['GET $_root'] = (_) => (
      200,
      {
        'items': [
          disputeRow('01xxk7q2', awaitingStaff: true, providerSilent: true),
        ],
        'next': 'c2',
      },
    );
    final page = await repo.disputes(StaffDisputeTab.open);
    expect(api.requests.last.url.queryParameters, {'tab': 'open'});
    expect(page.next, 'c2');
    final d = page.items.single;
    expect(
      (d.id, d.code, d.title),
      ('01xxk7q2', 'K7Q2', 'Hoàng Vũ · Chụp gia đình'),
    );
    expect(d.reason, DisputeReason.notAsSample);
    expect((d.open, d.ageHours, d.overdue), (true, 38, false));
    expect((d.awaitingStaff, d.providerSilent), (true, true));

    await repo.disputes(StaffDisputeTab.resolved, after: 'c2');
    expect(api.requests.last.url.queryParameters, {
      'tab': 'resolved',
      'after': 'c2',
    });
  });

  test('one dispute, decided', () async {
    api.routes['GET $_root/d1'] = (_) => (
      200,
      disputeDetail(
        disputeRow('01xxk7q2', open: false),
        outcome: disputeOutcomeJson,
        pendingApprovalId: 'ap1',
        alreadyRefunded: 100000,
      ),
    );
    final d = await repo.dispute('d1');
    expect(d.dispute.open, isFalse);
    expect(d.dispute.resolvedAt, DateTime.utc(2026, 12, 27, 3, 30));
    expect(d.description, 'Chỉ có 18/40 ảnh, nhiều ảnh mờ.');
    expect(d.evidenceFileIds, ['e1', 'e2']);
    expect(d.threadId, 't1');
    expect(
      [for (final m in d.milestones) (m.index, m.amount, m.state)],
      [
        (1, 1250000, StaffMilestoneState.paidOut),
        (2, 1250000, StaffMilestoneState.disputed),
      ],
    );
    expect(d.alreadyRefunded, 100000);
    expect((d.customerName, d.providerName), ('Thanh Hà', 'Hoàng Vũ'));
    expect(d.outcome?.kind, DisputeOutcomeKind.split);
    expect(d.outcome?.refundPercent, 40);
    expect(d.awaitsSecondApproval, isTrue);
  });

  test('what the role may not read is absent, not malformed', () async {
    api.routes['GET $_root/d1'] = (_) => (
      200,
      {
        ...disputeDetail(
          disputeRow('01xxk7q2'),
          summary: true,
          milestones: [
            {'index': null, 'amount': 90000, 'state': 'held'},
          ],
        ),
        'parties': {
          'customer': {'id': 'c1', 'displayName': null},
          'provider': null,
        },
      },
    );
    final d = await repo.dispute('d1');
    expect((d.description, d.threadId, d.outcome), (null, null, null));
    expect(d.evidenceFileIds, isEmpty);
    expect(d.awaitsSecondApproval, isFalse);
    expect(d.milestones.single.index, isNull);
    expect((d.customerName, d.providerName), (null, null));
  });

  test('an unknown state of the money is malformed', () async {
    api.routes['GET $_root/d1'] = (_) => (
      200,
      disputeDetail(
        disputeRow('01xxk7q2'),
        milestones: [
          {'index': 1, 'amount': 1, 'state': 'lost'},
        ],
      ),
    );
    await expectLater(
      repo.dispute('d1'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'malformed')),
    );
  });
}
