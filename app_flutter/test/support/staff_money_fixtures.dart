// test/support/staff_money_fixtures.dart
// Answers of the staff API, with every field of the contract: also those the
// app must not read, so a test can look for them.

/// In every field the phone must not show.
const staffSecret = 'BI MAT';

Map<String, Object?> payoutRowJson(
  String id, {
  String? name = 'Minh Trí',
  int amount = 2250000,
  List<String> chips = const ['first_payout'],
  String createdAt = '2026-12-27T04:05:00.000Z',
  bool awaiting = false,
}) => {
  'id': id,
  'payeeId': 'u-$id',
  'payeeName': name,
  'payeeKind': 'individual',
  'accountId': 'acc-1',
  'amountNet': amount,
  'itemCount': 2,
  'chips': chips,
  'createdAt': createdAt,
  'bankCode': 'VCB',
  'accountLast4': '6789',
  'awaitingApproval': awaiting,
  'ageHours': 3,
};

Map<String, Object?> payoutDetailJson(
  String id, {
  String status = 'needs_approval',
  String? holdReason,
  String? failureReason,
}) => {
  ...payoutRowJson(id),
  'status': status,
  'holderName': staffSecret,
  'nameStatus': 'pending_review',
  'activeFrom': null,
  'legalName': staffSecret,
  'items': [
    {
      'paymentId': 'pay-1',
      'amount': 2000000,
      'fee': 0,
      'tax': 200000,
      'net': 1800000,
      'discount': 0,
    },
    {
      'paymentId': 'pay-2',
      'amount': 500000,
      'fee': 0,
      'tax': 50000,
      'net': 450000,
      'discount': 0,
    },
  ],
  'totals': {
    'amount': 2500000,
    'platformFee': 0,
    'taxWithheld': 250000,
    'amountNet': 2250000,
  },
  'taxRateBp': 1000,
  'history': <Object?>[],
  'holdReason': holdReason,
  'failureReason': failureReason,
  'processingAt': null,
  'paidAt': null,
};

Map<String, Object?> refundRowJson(
  String id, {
  String? name = 'Nguyễn Thanh Hà',
  int amount = 750000,
  String createdAt = '2026-12-27T02:05:00.000Z',
  String? reason = 'late_transfer',
  String? failureReason,
}) => {
  'id': id,
  'createdAt': createdAt,
  'customerName': name,
  'amount': amount,
  'percent': 50,
  'reason': reason,
  'subject': 'booking',
  'method': 'bank_transfer',
  'ageHours': 5,
  'failureReason': failureReason,
};

Map<String, Object?> refundDetailJson(
  String id, {
  String status = 'failed',
  String? failureReason = 'payos_X12',
  bool destination = true,
}) => {
  ...refundRowJson(id, failureReason: failureReason),
  'status': status,
  'payment': {
    'amount': 1500000,
    'refundedAmount': 750000,
    'method': 'vietqr',
    'paidAt': '2026-12-20T02:00:00.000Z',
  },
  'attempts': 3,
  'lastAttemptAt': '2026-12-27T05:00:00.000Z',
  'destination': destination
      ? {
          'bankName': 'Vietcombank',
          'accountLast4': '4321',
          'holderName': staffSecret,
        }
      : null,
  'subjectId': 'b1',
  'manual': null,
};

Map<String, Object?> verificationRowJson(
  String uid, {
  String? name = 'Hoàng Vũ',
  String submittedAt = '2026-12-27T03:05:00.000Z',
  int attempt = 1,
  List<String> flags = const [],
  int lateHours = 0,
}) => {
  'uid': uid,
  'displayName': name,
  'providerType': 'individual',
  'city': 'Đà Nẵng',
  'status': 'submitted',
  'submittedAt': submittedAt,
  'decidedAt': null,
  'decidedByName': null,
  'attempt': attempt,
  'flags': flags,
  'lateHours': lateHours,
  'business': {'taxCode': staffSecret, 'name': staffSecret},
  'revokeNote': staffSecret,
  'awaitingApproval': false,
  'event': null,
};

Map<String, Object?> pageJson(
  List<Map<String, Object?>> items, {
  String? next,
}) => {'items': items, 'next': next};
