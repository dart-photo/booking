import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';

/// What S04.04 shows to pay one booking: the client mirror of
/// `bookings/{id}.checkout`, written by the `createPayment` callable (the
/// callable answers with the same fields, `expiresAt` as an ISO-8601 string).
class BookingCheckout {
  const BookingCheckout({
    required this.paymentId,
    required this.method,
    required this.amount,
    required this.expiresAt,
    required this.transferCode,
    required this.attempt,
    this.discountVnd,
    this.qrPayload,
    this.bankName,
    this.accountMasked,
    this.payUrl,
    this.bankAppsUrl,
  });

  final String paymentId;
  final PayMethod method;

  /// Integer VND, what the customer transfers (net of [discountVnd]).
  final int amount;

  /// UTC instant after which this QR / link no longer counts.
  final DateTime expiresAt;

  /// "PB XXXXXX": the transfer content that identifies the payment.
  final String transferCode;

  /// 1 for the first QR, 2 after "Tạo QR mới" and so on (at most 3).
  final int attempt;

  /// be#202: what a spot contribution reward took off; [amount] is already
  /// net of it. 0 when the draft previewed a discount this
  /// payment could not keep. Null without one.
  final int? discountVnd;

  /// VietQR (EMVCo) text to draw as a QR code; bank transfers only.
  final String? qrPayload;
  final String? bankName;
  final String? accountMasked;

  /// Wallet deep link / page (MoMo, ZaloPay).
  final String? payUrl;

  /// Where "Mở app ngân hàng" goes; null hides the button.
  final String? bankAppsUrl;

  bool isExpiredAt(DateTime now) => !now.isBefore(expiresAt);

  /// Time left at [now]; zero once expired, never negative.
  Duration remainingAt(DateTime now) {
    final left = expiresAt.difference(now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Converts checkout into generic PaymentInstructions.
  PaymentInstructions toInstructions() => PaymentInstructions(
        paymentId: paymentId,
        method: method,
        amount: amount,
        expiresAt: expiresAt,
        transferCode: transferCode,
        attempt: attempt,
        discountVnd: discountVnd,
        qrPayload: qrPayload,
        bankName: bankName,
        accountMasked: accountMasked,
        payUrl: payUrl,
        bankAppsUrl: bankAppsUrl,
      );

  @override
  bool operator ==(Object other) =>
      other is BookingCheckout &&
      other.paymentId == paymentId &&
      other.method == method &&
      other.amount == amount &&
      other.expiresAt == expiresAt &&
      other.transferCode == transferCode &&
      other.attempt == attempt &&
      other.discountVnd == discountVnd &&
      other.qrPayload == qrPayload &&
      other.bankName == bankName &&
      other.accountMasked == accountMasked &&
      other.payUrl == payUrl &&
      other.bankAppsUrl == bankAppsUrl;

  @override
  int get hashCode => Object.hash(
    paymentId,
    method,
    amount,
    expiresAt,
    transferCode,
    attempt,
    discountVnd,
    qrPayload,
    bankName,
    accountMasked,
    payUrl,
    bankAppsUrl,
  );
}
