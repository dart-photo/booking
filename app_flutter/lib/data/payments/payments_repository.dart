import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/payments/http_payments_repository.dart';
import 'package:photobooking/data/booking/booking_repository.dart'
    show BookingException;
import 'package:photobooking/data/payments/payment_history.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';

/// Simulated transfer kind for fake gateway testing (emulator/dev only).
enum FakeTransferKind {
  exact('exact'),
  under('under'),
  over('over'),
  wrongContent('wrong_content');

  const FakeTransferKind(this.code);

  /// Wire code of the callable's `kind`.
  final String code;
}

class PaymentCheck {
  const PaymentCheck({required this.paid, this.instructions});

  final bool paid;
  final PaymentInstructions? instructions;
}

abstract class PaymentsRepository {
  /// confirmFakePayment {paymentId, kind}: returns the outcome code
  /// ('paid', 'partial', 'paid_with_refund', 'needs_review', …).
  Future<String> confirmFake(
    String paymentId, {
    FakeTransferKind kind = FakeTransferKind.exact,
  });

  /// getPaymentInstructions {paymentId}; null when the payment is no longer open.
  Future<PaymentInstructions?> instructions(String paymentId);

  /// The payer's S22.01 rows, newest first, at most [limit]; rows with an
  /// unknown status or subject are kept as generic rows.
  Stream<List<PayerPaymentRow>> watchHistory(String uid, {required int limit});

  /// What is held and being refunded for [uid]; zero while none.
  Stream<PaymentTotals> watchTotals(String uid);

  /// The refund of [subject] waiting for the caller's account choice
  /// (S22.04), or null. Throws [BookingException].
  Future<PendingRefund?> pendingRefund(RefundSubject subject);

  /// Asks the bank for the holder name of another account for [refundId]
  /// (at most 20 tries a day per refund: `limit_exceeded`). Throws
  /// [BookingException] (`not_found`, `not_eligible`, `conflict`, …).
  Future<({String holderName, String bankName, String accountLast4})>
  lookupRefundAccount({
    required String refundId,
    required String bankCode,
    required String accountNumber,
  });

  /// Sends the waiting refund to the paying account or the looked-up one;
  /// returns the refund status (`pending`, `done`, …). A late choice returns
  /// the status the refund already has. Throws [BookingException].
  ///
  /// A [RefundAccountChoice.candidate] choice names the account the customer
  /// was shown ([shown]: bank code and last 4); the server answers
  /// `conflict` when its stored candidate is another account, or when the
  /// refund already went elsewhere (the 24-hour default or another choice).
  Future<String> chooseRefundAccount({
    required String refundId,
    required RefundAccountChoice use,
    ({String bankCode, String accountLast4})? shown,
  });
}

final paymentsRepositoryProvider = Provider<PaymentsRepository>(
  (ref) => HttpPaymentsRepository(
    ref.watch(apiClientProvider),
    channel: ref.watch(realtimeChannelProvider),
  ),
);

/// The signed-in payer's S22.01 rows, newest first; the argument is the row
/// limit. Empty when signed out.
final paymentHistoryProvider = StreamProvider.autoDispose
    .family<List<PayerPaymentRow>, int>((ref, limit) {
      final uid = ref.watch(authStateProvider).value?.uid;
      if (uid == null) return Stream.value(const <PayerPaymentRow>[]);
      return ref
          .watch(paymentsRepositoryProvider)
          .watchHistory(uid, limit: limit);
    });

/// The signed-in payer's held and refunding totals; zero when signed out.
final paymentTotalsProvider = StreamProvider.autoDispose<PaymentTotals>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return Stream.value(const PaymentTotals());
  return ref.watch(paymentsRepositoryProvider).watchTotals(uid);
});
