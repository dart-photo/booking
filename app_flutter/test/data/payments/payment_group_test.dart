import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/payments/payment_group.dart';

Map<String, dynamic> _doc() => {
  'payerId': 'c1',
  'lines': [
    {
      'paymentId': 'p1',
      'kind': 'booking',
      'subjectType': 'booking',
      'subjectId': 'b1',
      'payeeId': 'ph1',
      'amount': 1000000,
    },
    {
      'paymentId': 'p2',
      'kind': 'entry_ticket',
      'subjectType': 'event_registration',
      'subjectId': 'r1',
      'payeeId': 'org1',
      'amount': 140000,
    },
    {'paymentId': 'p3', 'kind': 'unknown_kind', 'amount': 5},
  ],
  'total': 1140000,
  'status': 'paid',
  'expiresAt': '2026-11-01T00:15:00Z',
  'createdAt': '2026-11-01T00:00:00Z',
  'updatedAt': '2026-11-01T00:05:00Z',
};

void main() {
  test('PaymentGroup.fromDoc lists lines with kind and payee', () {
    final g = PaymentGroup.fromDoc('g1', _doc())!;
    expect(g.id, 'g1');
    expect(g.payerId, 'c1');
    expect(g.lines.map((l) => l.kind), [
      PaymentLineKind.booking,
      PaymentLineKind.entryTicket,
    ]);
    expect(g.lines.map((l) => l.payeeId), ['ph1', 'org1']);
    expect(g.lines.last.subjectId, 'r1');
    expect(g.total, 1140000);
    expect(g.status, PaymentGroupStatus.paid);
    expect(g.expiresAt, DateTime.parse('2026-11-01T00:15:00Z'));
    expect(g.amountOf(PaymentLineKind.entryTicket), 140000);
    expect(g.amountOf(PaymentLineKind.venueFee), 0);
    expect(PaymentGroup.fromDoc('g1', null), isNull);
    expect(
      PaymentGroup.fromDoc('g1', {..._doc(), 'status': '?'})!.status,
      PaymentGroupStatus.created,
    );
  });

  test('the fake repository watches a group and its changes', () async {
    final repo = FakePaymentGroupRepository();
    expect(await repo.watch('g1').first, isNull);
    repo.put(PaymentGroup.fromDoc('g1', _doc())!);
    expect((await repo.watch('g1').first)!.total, 1140000);
  });
}
