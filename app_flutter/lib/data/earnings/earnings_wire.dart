// lib/data/earnings/earnings_wire.dart
import 'package:photobooking/data/earnings/earnings.dart';

int _int(Object? v, [int fallback = 0]) => v is num ? v.toInt() : fallback;

int? _intOrNull(Object? v) => v is num ? v.toInt() : null;

String _str(Object? v) => v is String ? v : '';

/// The API's ISO-8601 string (or an already parsed instant) as UTC.
DateTime? _time(Object? v) => switch (v) {
  DateTime d => d.toUtc(),
  String s => DateTime.tryParse(s)?.toUtc(),
  _ => null,
};

/// Parses the earnings totals; a missing one is all zero.
EarningsSummary earningsSummaryFrom(
  Map<String, dynamic>? d, {
  bool fromCache = false,
}) {
  if (d == null) return EarningsSummary(fromCache: fromCache);
  final last = d['lastPayout'];
  return EarningsSummary(
    heldVnd: _int(d['heldAmount']),
    soonVnd: _int(d['soonAmount']),
    receivedVnd: _int(d['receivedAmount']),
    lastPayoutFailed: last is Map && last['status'] == 'failed',
    lastPayoutAt: last is Map ? _time(last['at']) : null,
    fromCache: fromCache,
  );
}

/// Parses an earnings row; null for an unknown state code.
/// A row written before the breakdown existed reads fee 0, tax 0,
/// net = amount, estimated, no milestones.
EarningItem? earningItemFrom(String id, Map<String, dynamic> d) {
  final state = EarningState.fromCode(d['state']);
  if (state == null) return null;
  final reason = d['holdReason'];
  final amount = _int(d['amount']);
  return EarningItem(
    id: id,
    subjectType: _str(d['subjectType']),
    subjectId: _str(d['subjectId']),
    counterpartName: _str(d['counterpartName']),
    subjectLabel: _str(d['subjectLabel']),
    day: _str(d['day']),
    amountVnd: amount,
    state: state,
    holdReason: reason is String && reason.isNotEmpty ? reason : null,
    paidOutAt: _time(d['paidOutAt']),
    feeVnd: _int(d['platformFee']),
    taxVnd: _int(d['taxWithheld']),
    netVnd: _int(d['netAmount'], amount),
    feeRateBp: _int(d['feeRateBp']),
    taxRateBp: _int(d['taxRateBp']),
    estimated: d['estimated'] != false,
    milestonesDone: _intOrNull(d['milestonesDone']),
    milestonesTotal: _intOrNull(d['milestonesTotal']),
    milestonesRefunded: switch (d['milestonesRefunded']) {
      final List<Object?> list => [
        for (final k in list)
          if (k is String && (k == 'shoot' || k == 'delivery')) k,
      ],
      _ => const <String>[],
    },
  );
}

/// Parses the payout account view. Reads only the masked fields. A view written
/// before the name check reads `matched`, active from `updatedAt`.
PayoutAccountView? payoutAccountViewFrom(Map<String, dynamic>? d) {
  if (d == null) return null;
  final id = d['accountId'];
  final bank = d['bankCode'];
  final last4 = d['accountLast4'];
  final holder = d['holderName'];
  if (id is! String ||
      bank is! String ||
      last4 is! String ||
      holder is! String) {
    return null;
  }
  final updatedAt =
      _time(d['updatedAt']) ??
      DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  return PayoutAccountView(
    accountId: id,
    bankCode: bank,
    accountLast4: last4,
    holderName: holder,
    updatedAt: updatedAt,
    activeFrom: _time(d['activeFrom']) ?? updatedAt,
    nameStatus: PayoutNameStatus.fromCode(d['nameStatus']),
  );
}
