import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/payments/payment_history.dart';
import 'package:photobooking/data/payments/payments_repository.dart';

import '../../support/fake_payments_repository.dart';

void main() {
  group('payerRowFrom', () {
    test('discountVnd is read beside the net amount; missing is 0', () {
      final row = payerRowFrom('p1', {'amount': 900000, 'discountVnd': 100000})!;
      expect(row.amount, 900000);
      expect(row.discountVnd, 100000);
      expect(payerRowFrom('p2', {'amount': 900000})!.discountVnd, 0);
    });

    test('PaymentTotals parses held and refunding; missing is zero', () {
      final t = paymentTotalsFrom({'held': 1500000, 'refunding': 200000});
      expect(t.held, 1500000);
      expect(t.refunding, 200000);
      final none = paymentTotalsFrom(null);
      expect(none.held, 0);
      expect(none.refunding, 0);
    });
  });

  group('pendingRefundFrom', () {
    test('PendingRefund parses payer and confirmBy, and null', () {
      final p = pendingRefundFrom({
        'refundId': 'r1',
        'amount': 750000,
        'payer': {
          'bankName': 'Vietcombank',
          'accountLast4': '6789',
          'holderName': 'NGUYEN THANH HA',
        },
        'confirmBy': '2026-10-11T03:00:00.000Z',
      })!;
      expect(p.refundId, 'r1');
      expect(p.amount, 750000);
      expect(p.payer?.bankName, 'Vietcombank');
      expect(p.payer?.accountLast4, '6789');
      expect(p.payer?.holderName, 'NGUYEN THANH HA');
      expect(p.confirmBy, DateTime.utc(2026, 10, 11, 3));

      final noPayer = pendingRefundFrom(<Object?, Object?>{
        'refundId': 'r2',
        'amount': 300000,
        'payer': null,
        'confirmBy': null,
      })!;
      expect(noPayer.payer, isNull);
      expect(noPayer.confirmBy, isNull);

      expect(pendingRefundFrom(null), isNull);
    });
  });

  group('FirebasePaymentsRepository (Firestore)', () {
  });

  group('providers', () {

    test('signed out → no rows and zero totals', () async {
      final container = ProviderContainer(
        overrides: [
          paymentsRepositoryProvider.overrideWithValue(
            FakePaymentsRepository(),
          ),
          authStateProvider.overrideWith((ref) => Stream.value(null)),
        ],
      );
      addTearDown(container.dispose);
      final sub = container.listen(paymentHistoryProvider(20), (_, _) {});
      final totalsSub = container.listen(paymentTotalsProvider, (_, _) {});
      addTearDown(sub.close);
      addTearDown(totalsSub.close);
      await container.read(authStateProvider.future);
      expect(await container.read(paymentHistoryProvider(20).future), isEmpty);
      expect((await container.read(paymentTotalsProvider.future)).held, 0);
    });
  });
}
