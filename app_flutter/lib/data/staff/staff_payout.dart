// lib/data/staff/staff_payout.dart
import 'package:flutter/foundation.dart' show immutable;

import 'package:photobooking/data/staff/staff_json.dart';

/// The tabs of S23.02 on the phone, by the server's `tab` code.
enum StaffPayoutTab {
  needsApproval('needs_approval'),
  onHold('on_hold'),
  failed('failed');

  const StaffPayoutTab(this.code);
  final String code;

  /// The first tab for anything else.
  static StaffPayoutTab fromCode(String? code) =>
      values.firstWhere((t) => t.code == code, orElse: () => needsApproval);
}

enum StaffPayoutStatus {
  pending('pending'),
  needsApproval('needs_approval'),
  onHold('on_hold'),
  processing('processing'),
  paid('paid'),
  failed('failed');

  const StaffPayoutStatus(this.code);
  final String code;

  /// Null for a state this app does not know, which can do nothing here.
  static StaffPayoutStatus? fromCode(String code) =>
      values.where((s) => s.code == code).firstOrNull;

  /// Later than this the money may be on its way.
  bool get canHold => this == pending || this == needsApproval;
}

/// Why finance should look twice.
enum StaffPayoutFlag {
  firstPayout('first_payout'),
  nameReview('name_review'),
  repeatedFailure('repeated_failure'),
  accountLocked('account_locked');

  const StaffPayoutFlag(this.code);
  final String code;

  static StaffPayoutFlag? _fromCode(Object? code) =>
      values.where((f) => f.code == code).firstOrNull;
}

/// One payout of the S23.02 list. The names from the identity check and from
/// the bank account stay on the dashboard: the answer may carry them, the app
/// does not read them.
@immutable
class StaffPayout {
  const StaffPayout({
    required this.id,
    required this.amount,
    required this.createdAt,
    this.payeeName,
    this.flags = const [],
    this.bankCode,
    this.accountLast4,
    this.awaitingSecond = false,
  });

  factory StaffPayout.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffPayout(
      id: j.str('id'),
      payeeName: j.optStr('payeeName'),
      amount: j.integer('amountNet'),
      flags: j
          .list('chips', StaffPayoutFlag._fromCode)
          .nonNulls
          .toList(growable: false),
      createdAt: j.time('createdAt'),
      bankCode: j.optStr('bankCode'),
      accountLast4: j.optStr('accountLast4'),
      awaitingSecond: j.boolean('awaitingApproval'),
    );
  }

  final String id;

  /// The name on the profile.
  final String? payeeName;

  /// What the payee receives, in đồng.
  final int amount;
  final List<StaffPayoutFlag> flags;

  /// UTC.
  final DateTime createdAt;
  final String? bankCode;
  final String? accountLast4;

  /// One person has agreed on the dashboard, a second one must.
  final bool awaitingSecond;
}

/// One booking or ticket inside a payout, in đồng.
@immutable
class StaffPayoutItem {
  const StaffPayoutItem({
    required this.amount,
    required this.fee,
    required this.tax,
    required this.net,
    required this.discount,
  });

  factory StaffPayoutItem.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffPayoutItem(
      amount: j.integer('amount'),
      fee: j.integer('fee'),
      tax: j.integer('tax'),
      net: j.integer('net'),
      discount: j.integer('discount'),
    );
  }

  final int amount;
  final int fee;
  final int tax;
  final int net;

  /// Paid by the platform as a spot contribution reward.
  final int discount;
}

@immutable
class StaffPayoutDetail {
  const StaffPayoutDetail({
    required this.payout,
    required this.status,
    required this.items,
    required this.total,
    required this.fee,
    required this.tax,
    this.holdReason,
    this.failureReason,
  });

  factory StaffPayoutDetail.fromJson(Object? json) {
    final j = StaffJson(json);
    final totals = j.object('totals');
    return StaffPayoutDetail(
      payout: StaffPayout.fromJson(json),
      status: StaffPayoutStatus.fromCode(j.str('status')),
      items: j.list('items', StaffPayoutItem.fromJson),
      total: totals.integer('amount'),
      fee: totals.integer('platformFee'),
      tax: totals.integer('taxWithheld'),
      holdReason: j.optStr('holdReason'),
      failureReason: j.optStr('failureReason'),
    );
  }

  final StaffPayout payout;
  final StaffPayoutStatus? status;
  final List<StaffPayoutItem> items;

  /// Before the fee and the tax; what is left is [StaffPayout.amount].
  final int total;
  final int fee;
  final int tax;

  /// What staff wrote, or a code of the system.
  final String? holdReason;

  /// A code of the payment gateway.
  final String? failureReason;
}

@immutable
class StaffPayoutCounts {
  const StaffPayoutCounts({
    required this.needsApproval,
    required this.onHold,
    required this.failed,
  });

  factory StaffPayoutCounts.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffPayoutCounts(
      needsApproval: j.integer('needsApproval'),
      onHold: j.integer('onHold'),
      failed: j.integer('failed'),
    );
  }

  final int needsApproval;
  final int onHold;
  final int failed;

  int of(StaffPayoutTab tab) => switch (tab) {
    StaffPayoutTab.needsApproval => needsApproval,
    StaffPayoutTab.onHold => onHold,
    StaffPayoutTab.failed => failed,
  };
}
