// test/data/payments/http_payments_repository_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/booking/booking_repository.dart'
    show BookingException;
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/payments/http_payments_repository.dart';
import 'package:photobooking/data/payments/payment_history.dart';
import 'package:photobooking/data/payments/payments_repository.dart';

import '../http/mock_api.dart';

Map<String, Object?> _row(String id, String createdAt, {String status = 'held'}) => {
  'paymentId': id,
  'payerId': 'u1',
  'subjectType': 'booking',
  'subjectId': 'b_$id',
  'eventId': null,
  'photographerName': 'Minh Trí',
  'serviceName': 'Chân dung',
  'eventTitle': null,
  'quantity': null,
  'areaLabel': null,
  'day': '2026-10-15',
  'method': 'bank_qr',
  'amount': 1000000,
  'status': status,
  'open': true,
  'toPlatform': false,
  'heldAmount': 1000000,
  'refundingAmount': 0,
  'refundedAmount': 0,
  'searching': false,
  'cancelled': false,
  'refunds': <Object>[],
  'createdAt': createdAt,
  'paidAt': createdAt,
  'updatedAt': createdAt,
};

void main() {
  group('HttpPaymentsRepository (#53 A1)', () {
    test('instructions of a created payment; null once it is no longer open', () async {
      var open = true;
      final mock = MockApi({
        'GET /v1/payments/pay1/instructions': (_) => (
          200,
          {
            'instructions': open
                ? {
                    'paymentId': 'pay1',
                    'subjectType': 'booking',
                    'subjectId': 'b1',
                    'method': 'bank_qr',
                    'amount': 1000000,
                    'expiresAt': '2026-10-10T08:15:00.000Z',
                    'transferCode': 'PB ABCDEF',
                    'attempt': 1,
                  }
                : null,
          },
        ),
      });
      final repo = HttpPaymentsRepository(mock.api());
      final i = await repo.instructions('pay1');
      expect(i?.transferCode, 'PB ABCDEF');
      expect(i?.expiresAt, DateTime.utc(2026, 10, 10, 8, 15));
      open = false;
      expect(await repo.instructions('pay1'), isNull);
    });

    test('confirmFake returns the outcome and sends an Idempotency-Key', () async {
      final mock = MockApi({
        'POST /v1/payments/pay1/fake-confirm': (r) => (200, {'outcome': 'paid'}),
      });
      final repo = HttpPaymentsRepository(mock.api());
      expect(await repo.confirmFake('pay1', kind: FakeTransferKind.under), 'paid');
      expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
      expect(mock.requests.single.body, contains('"kind":"under"'));
    });

    test('history is newest first and refetches on a user:<uid>:payments event', () async {
      var rows = [_row('p2', '2026-10-11T08:00:00.000Z')];
      final mock = MockApi({
        'GET /v1/me/payments': (_) => (200, {'items': rows, 'next': null}),
        'GET /v1/me/payments/totals': (_) => (200, {'held': 1000000, 'refunding': 0}),
      });
      final channel = FakeRealtimeChannel();
      final repo = HttpPaymentsRepository(mock.api(), channel: channel);
      final seen = <List<String>>[];
      final sub = repo.watchHistory('u1', limit: 20).listen((r) => seen.add([for (final x in r) x.paymentId]));
      await pumpEventQueue();
      rows = [_row('p3', '2026-10-12T08:00:00.000Z'), ...rows];
      channel.emit(const ChangeEvent(topic: 'user:u1:payments', kind: 'changed'));
      // watchQuery refetches after 300 ms of quiet.
      await Future<void>.delayed(const Duration(milliseconds: 400));
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.last, ['p3', 'p2']);
      expect(mock.requests.first.url.queryParameters['limit'], '20');
      final totals = await repo.watchTotals('u1').first;
      expect([totals.held, totals.refunding], [1000000, 0]);
    });

    test('limit_exceeded maps to BookingException(limit_exceeded); the choice sends an Idempotency-Key', () async {
      final mock = MockApi({
        'POST /v1/refunds/rf1/account-lookup': (_) => (429, apiError('limit_exceeded')),
        'POST /v1/refunds/rf1/account': (_) => (200, {'status': 'pending'}),
        'GET /v1/refunds/pending': (r) => (200, {'refund': r.url.queryParameters['bookingId'] == 'b1' ? {'refundId': 'rf1', 'amount': 1, 'payer': null, 'confirmBy': null} : null}),
      });
      final repo = HttpPaymentsRepository(mock.api());
      await expectLater(
        repo.lookupRefundAccount(refundId: 'rf1', bankCode: 'MB', accountNumber: '0011001234'),
        throwsA(isA<BookingException>().having((e) => e.code, 'code', 'limit_exceeded')),
      );
      expect(await repo.chooseRefundAccount(refundId: 'rf1', use: RefundAccountChoice.payer), 'pending');
      expect(mock.requests.last.headers['idempotency-key'], isNotEmpty);
      expect((await repo.pendingRefund(const BookingRefund('b1')))?.refundId, 'rf1');
    });

    test('a network error maps to network', () async {
      final api = ApiClient(
        baseUrl: Uri.parse('http://api.test'),
        tokens: const StaticIdTokenSource('t0'),
        client: MockClient((_) async => throw http.ClientException('down')),
      );
      await expectLater(
        HttpPaymentsRepository(api).instructions('pay1'),
        throwsA(isA<BookingException>().having((e) => e.code, 'code', 'network')),
      );
    });
  });

  test('payerRowFrom parses ISO strings and the payment models import no Firestore type', () {
    final row = payerRowFrom('p1', _row('p1', '2026-10-11T08:00:00.000Z'));
    expect(row?.createdAt, DateTime.utc(2026, 10, 11, 8));
    for (final f in ['payment_history.dart', 'payment_instructions.dart']) {
      expect(File('lib/data/payments/$f').readAsStringSync(), isNot(contains('cloud_firestore')), reason: f);
    }
  });
}
