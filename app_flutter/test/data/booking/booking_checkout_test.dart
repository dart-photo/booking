import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_repository.dart';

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
}
