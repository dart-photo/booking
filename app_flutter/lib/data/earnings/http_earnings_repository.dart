// lib/data/earnings/http_earnings_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/earnings/earnings.dart';
import 'package:photobooking/data/earnings/earnings_repository.dart';
import 'package:photobooking/data/earnings/earnings_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';

/// `EarningsRepository` over the booking-be API (#53): S06.05 totals and rows
/// live on `user:<uid>:earnings`, the masked payout account on
/// `user:<uid>:payout_account`; refusals leave as [PayoutAccountError] with the
/// server's code. Never logs or keeps an account number.
class HttpEarningsRepository implements EarningsRepository {
  HttpEarningsRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw PayoutAccountError(e.code);
    }
  }

  static Map<String, dynamic> _map(Object? json) => json is Map<String, dynamic>
      ? json
      : throw const PayoutAccountError('unknown');

  @override
  Stream<EarningsSummary> watchSummary(String uid) => watchQuery(
    topics: ['user:$uid:earnings'],
    channel: channel,
    fetch: () => _guard(
      () async =>
          earningsSummaryFrom(_map(await _api.get(ApiPaths.myEarnings))),
    ),
  );

  @override
  Stream<List<EarningItem>> watchItems(String uid, {required int limit}) =>
      watchQuery(
        topics: ['user:$uid:earnings'],
        channel: channel,
        fetch: () => _guard(() async {
          final items = _map(
            await _api.get(ApiPaths.myEarningItems, query: {'limit': '$limit'}),
          )['items'];
          return [
            if (items is List)
              for (final i in items)
                if (i is Map<String, dynamic> && i['id'] is String)
                  ?earningItemFrom(i['id'] as String, i),
          ];
        }),
      );

  @override
  Stream<PayoutAccountView?> watchAccount(String uid) => watchQuery(
    topics: ['user:$uid:payout_account'],
    channel: channel,
    fetch: () => _guard(() async {
      final account = _map(await _api.get(ApiPaths.myPayoutAccount))['account'];
      return account is Map<String, dynamic>
          ? payoutAccountViewFrom(account)
          : null;
    }),
  );

  @override
  Future<PayoutNameLookup> lookupAccountName({
    required String bankCode,
    required String accountNumber,
  }) => _guard(() async {
    final d = _map(
      await _api.post(ApiPaths.payoutNameLookup, {
        'bankCode': bankCode,
        'accountNumber': accountNumber,
      }),
    );
    return PayoutNameLookup(
      decision: PayoutNameDecision.fromCode(d['decision']),
      holderName: d['holderName'] is String ? d['holderName'] as String : null,
      verifiedName: d['verifiedName'] is String
          ? d['verifiedName'] as String
          : null,
    );
  });

  @override
  Future<PayoutOtpTicket> requestAccountOtp({
    required String bankCode,
    required String accountNumber,
  }) => _guard(() async {
    final d = _map(
      await _api.post(ApiPaths.payoutOtp, {
        'bankCode': bankCode,
        'accountNumber': accountNumber,
      }),
    );
    final last4 = d['phoneLast4'];
    if (last4 is! String) throw const PayoutAccountError('unknown');
    return PayoutOtpTicket(
      phoneLast4: last4,
      expiresInSeconds: d['expiresInSeconds'] is int
          ? d['expiresInSeconds'] as int
          : 300,
      resendInSeconds: d['resendInSeconds'] is int
          ? d['resendInSeconds'] as int
          : 60,
    );
  });

  @override
  Future<({String accountId, String accountLast4, DateTime activeFrom})>
  saveAccount({
    required String bankCode,
    required String accountNumber,
    String? otpCode,
  }) => _guard(() async {
    final d = _map(
      await _api.put(ApiPaths.myPayoutAccount, {
        'bankCode': bankCode,
        'accountNumber': accountNumber,
        'otpCode': ?otpCode,
      }, idempotencyKey: newUlid()),
    );
    final id = d['accountId'];
    final last4 = d['accountLast4'];
    if (id is! String || last4 is! String) {
      throw const PayoutAccountError('unknown');
    }
    final from = d['activeFrom'];
    return (
      accountId: id,
      accountLast4: last4,
      activeFrom:
          (from is String ? DateTime.tryParse(from)?.toUtc() : null) ??
          DateTime.now().toUtc(),
    );
  });
}
