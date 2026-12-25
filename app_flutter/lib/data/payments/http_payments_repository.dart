// lib/data/payments/http_payments_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/booking/booking_repository.dart'
    show BookingException;
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/payments/payment_history.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';
import 'package:photobooking/data/payments/payments_repository.dart';

/// `PaymentsRepository` over the booking-be API (#53). The payer's history and
/// totals are live through `user:<uid>:payments`; a refusal leaves as a
/// [BookingException] with the server's code (`network` when unreachable).
class HttpPaymentsRepository implements PaymentsRepository {
  HttpPaymentsRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw BookingException(e.code);
    }
  }

  static Map<String, dynamic> _map(Object? json) => json is Map<String, dynamic>
      ? json
      : throw const BookingException('unknown');

  @override
  Future<String> confirmFake(
    String paymentId, {
    FakeTransferKind kind = FakeTransferKind.exact,
  }) => _guard(() async {
    final d = _map(
      await _api.post(ApiPaths.paymentFakeConfirm(paymentId), {
        'kind': kind.code,
      }, idempotencyKey: newUlid()),
    );
    final outcome = d['outcome'];
    return outcome is String ? outcome : 'needs_review';
  });

  @override
  Future<PaymentInstructions?> instructions(String paymentId) => _guard(
    () async => paymentInstructionsFrom(
      _map(await _api.get(ApiPaths.paymentInstructions(paymentId)))['instructions'],
    ),
  );

  @override
  Stream<List<PayerPaymentRow>> watchHistory(String uid, {required int limit}) =>
      watchQuery(
        topics: ['user:$uid:payments'],
        channel: channel,
        fetch: () => _guard(() async {
          final d = _map(
            await _api.get(ApiPaths.myPayments, query: {'limit': '$limit'}),
          );
          final items = d['items'];
          return [
            if (items is List)
              for (final r in items)
                if (r is Map<String, dynamic> && r['paymentId'] is String)
                  ?payerRowFrom(r['paymentId'] as String, r),
          ];
        }),
      );

  @override
  Stream<PaymentTotals> watchTotals(String uid) => watchQuery(
    topics: ['user:$uid:payments'],
    channel: channel,
    fetch: () => _guard(
      () async => paymentTotalsFrom(_map(await _api.get(ApiPaths.myPaymentTotals))),
    ),
  );

  @override
  Future<PendingRefund?> pendingRefund(RefundSubject subject) => _guard(
    () async => pendingRefundFrom(
      _map(await _api.get(ApiPaths.pendingRefund, query: subject.payload))['refund'],
    ),
  );

  @override
  Future<({String holderName, String bankName, String accountLast4})>
  lookupRefundAccount({
    required String refundId,
    required String bankCode,
    required String accountNumber,
  }) => _guard(() async {
    final d = _map(
      await _api.post(ApiPaths.refundAccountLookup(refundId), {
        'bankCode': bankCode,
        'accountNumber': accountNumber,
      }),
    );
    if (d['holderName'] is! String ||
        d['bankName'] is! String ||
        d['accountLast4'] is! String) {
      throw const BookingException('unknown');
    }
    return (
      holderName: d['holderName'] as String,
      bankName: d['bankName'] as String,
      accountLast4: d['accountLast4'] as String,
    );
  });

  @override
  Future<String> chooseRefundAccount({
    required String refundId,
    required RefundAccountChoice use,
    ({String bankCode, String accountLast4})? shown,
  }) => _guard(() async {
    final d = _map(
      await _api.post(ApiPaths.refundAccount(refundId), {
        'use': use.code,
        if (shown != null) ...{
          'bankCode': shown.bankCode,
          'accountLast4': shown.accountLast4,
        },
      }, idempotencyKey: newUlid()),
    );
    final status = d['status'];
    if (status is! String) throw const BookingException('unknown');
    return status;
  });
}
