import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/payments/payment_instructions.dart' hide paymentInstructionsFrom;

void main() {
  final at = DateTime.utc(2026, 10, 10, 3, 0);

  group('paymentInstructionsFrom', () {
  });

  group('expiry and duration', () {
    test('remainingAt never goes negative and isExpiredAt flips at expiresAt', () {
      final ins = PaymentInstructions(
        paymentId: 'p1',
        method: PayMethod.bankQr,
        amount: 500000,
        expiresAt: at,
        transferCode: 'PB 112233',
      );
      final before = at.subtract(const Duration(minutes: 5));
      expect(ins.isExpiredAt(before), isFalse);
      expect(ins.remainingAt(before), const Duration(minutes: 5));

      expect(ins.isExpiredAt(at), isTrue);
      expect(ins.remainingAt(at), Duration.zero);

      final after = at.add(const Duration(minutes: 10));
      expect(ins.isExpiredAt(after), isTrue);
      expect(ins.remainingAt(after), Duration.zero);
    });
  });

  test('BookingCheckout.toInstructions keeps every field and the attempt', () {
    final checkout = BookingCheckout(
      paymentId: 'pay_b1',
      method: PayMethod.bankQr,
      amount: 1500000,
      expiresAt: at,
      transferCode: 'PB B00K01',
      attempt: 2,
      qrPayload: 'payload_qr',
      bankName: 'Vietcombank',
      accountMasked: '1234 •••• 5678',
      payUrl: 'https://pay.test/b1',
      bankAppsUrl: 'https://bankapps.test',
    );

    final ins = checkout.toInstructions();
    expect(ins.paymentId, 'pay_b1');
    expect(ins.method, PayMethod.bankQr);
    expect(ins.amount, 1500000);
    expect(ins.expiresAt, at);
    expect(ins.transferCode, 'PB B00K01');
    expect(ins.attempt, 2);
    expect(ins.qrPayload, 'payload_qr');
    expect(ins.bankName, 'Vietcombank');
    expect(ins.accountMasked, '1234 •••• 5678');
    expect(ins.payUrl, 'https://pay.test/b1');
    expect(ins.bankAppsUrl, 'https://bankapps.test');
  });
}
