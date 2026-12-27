import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';

import '../../support/booking_fixtures.dart';

void main() {

  test('PayMethod.fromCode round-trips', () {
    for (final m in PayMethod.values) {
      expect(PayMethod.fromCode(m.code), m);
    }
    expect(PayMethod.bankQr.code, 'bank_qr');
    expect(PayMethod.momo.code, 'momo');
    expect(PayMethod.zaloPay.code, 'zalopay');
    expect(PayMethod.fromCode('cash'), isNull);
    expect(PayMethod.fromCode(null), isNull);
  });

  test('FakeTransferKind codes match the callable', () {
    expect(FakeTransferKind.exact.code, 'exact');
    expect(FakeTransferKind.under.code, 'under');
    expect(FakeTransferKind.over.code, 'over');
    expect(FakeTransferKind.wrongContent.code, 'wrong_content');
  });

  test('bookingErrorOf maps payment_attempts_exceeded', () {
    expect(
      bookingErrorOf(const BookingException('payment_attempts_exceeded')),
      BookingErrorCode.paymentAttemptsExceeded,
    );
  });

  group('contribution discount (be#202)', () {
    Map<String, Object?> checkout([Map<String, Object?> extra = const {}]) => {
      'paymentId': 'pay_b1',
      'method': 'bank_qr',
      'amount': 900000,
      'expiresAt': '2026-10-10T03:00:00.000Z',
      'transferCode': 'PB 7F3K2Q',
      'attempt': 1,
      ...extra,
    };

    test('paidVnd is the deposit less the discount, the deposit without one', () {
      final b = makeTestBooking(deposit: 1000000);
      expect(b.discountVnd, isNull);
      expect(b.paidVnd, 1000000);
      expect(b.copyWith(discountVnd: 0).paidVnd, 1000000);
      expect(b.copyWith(discountVnd: 100000).paidVnd, 900000);
    });

    test('a booking reads and writes discountVnd; absent stays null', () {
      final json = bookingToJson(makeTestBooking(deposit: 1000000));
      expect(json.containsKey('discountVnd'), isFalse);
      expect(bookingFromJson(json).discountVnd, isNull);
      final b = bookingFromJson({...json, 'discountVnd': 100000});
      expect(b.discountVnd, 100000);
      expect(b.paidVnd, 900000);
      expect(bookingToJson(b)['discountVnd'], 100000);
    });

    test('checkout.amount is already net: nothing is taken off twice', () {
      final c = checkoutFromJson(checkout({'discountVnd': 100000}));
      expect(c.amount, 900000);
      expect(c.discountVnd, 100000);
      final ins = c.toInstructions();
      expect(ins.amount, 900000);
      expect(ins.discountVnd, 100000);
      expect(checkoutFromJson(checkout()).discountVnd, isNull);
      expect(checkoutFromJson(checkout({'discountVnd': 0})).discountVnd, 0);
      expect(checkoutFromJson(checkout()) == c, isFalse);
    });

    test('paymentInstructionsFrom reads discountVnd', () {
      final ins = paymentInstructionsFrom(checkout({'discountVnd': 100000}))!;
      expect(ins.amount, 900000);
      expect(ins.discountVnd, 100000);
      expect(paymentInstructionsFrom(checkout())!.discountVnd, isNull);
    });
  });
}
