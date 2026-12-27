// lib/data/staff/staff_refund.dart
import 'package:flutter/foundation.dart' show immutable;

import 'package:photobooking/data/staff/staff_json.dart';

/// The server lists the phone reads; money held for long and the refunds made
/// by hand stay on the dashboard.
enum StaffRefundList {
  failed('failed'),
  stale('stale'),
  awaitingAccount('awaiting_account');

  const StaffRefundList(this.code);
  final String code;
}

/// The tabs of S23.03 on the phone.
enum StaffRefundTab {
  failed([StaffRefundList.failed]),

  /// "Chờ lâu": no answer from the gateway, or the customer has not chosen an
  /// account.
  waiting([StaffRefundList.stale, StaffRefundList.awaitingAccount]);

  const StaffRefundTab(this.lists);
  final List<StaffRefundList> lists;
}

enum StaffRefundStatus {
  awaitingAccount('awaiting_account'),
  pending('pending'),
  done('done'),
  failed('failed');

  const StaffRefundStatus(this.code);
  final String code;

  static StaffRefundStatus? fromCode(String code) =>
      values.where((s) => s.code == code).firstOrNull;
}

/// What the money was paid for.
enum StaffRefundSubject {
  booking,
  ticket,
  instant,
  transfer,
  verification;

  static StaffRefundSubject? fromCode(String code) => values.asNameMap()[code];
}

/// One refund of the S23.03 list.
@immutable
class StaffRefund {
  const StaffRefund({
    required this.id,
    required this.amount,
    required this.percent,
    required this.createdAt,
    this.status,
    this.customerName,
    this.subject,
    this.reason,
    this.failureReason,
  });

  /// A row says nothing about its state; the list it came from does.
  factory StaffRefund.fromJson(Object? json, {StaffRefundStatus? status}) {
    final j = StaffJson(json);
    return StaffRefund(
      id: j.str('id'),
      amount: j.integer('amount'),
      percent: j.integer('percent'),
      createdAt: j.time('createdAt'),
      status: status,
      customerName: j.optStr('customerName'),
      subject: StaffRefundSubject.fromCode(j.str('subject')),
      reason: j.optStr('reason'),
      failureReason: j.optStr('failureReason'),
    );
  }

  final String id;

  /// In đồng.
  final int amount;

  /// Of what was paid; 0 when the server does not know.
  final int percent;

  /// UTC.
  final DateTime createdAt;

  /// Null for a state this app does not know.
  final StaffRefundStatus? status;
  final String? customerName;
  final StaffRefundSubject? subject;

  /// A code of the system, or what was written when cancelling.
  final String? reason;

  /// A code of the payment gateway.
  final String? failureReason;
}

@immutable
class StaffRefundDetail {
  const StaffRefundDetail({
    required this.refund,
    required this.attempts,
    this.lastAttemptAt,
    this.bankName,
    this.accountLast4,
  });

  factory StaffRefundDetail.fromJson(Object? json) {
    final j = StaffJson(json);
    final to = j.optObject('destination');
    return StaffRefundDetail(
      refund: StaffRefund.fromJson(
        json,
        status: StaffRefundStatus.fromCode(j.str('status')),
      ),
      attempts: j.integer('attempts'),
      lastAttemptAt: j.optTime('lastAttemptAt'),
      bankName: to?.str('bankName'),
      accountLast4: to?.str('accountLast4'),
    );
  }

  final StaffRefund refund;

  /// How many times it was sent to the gateway.
  final int attempts;

  /// UTC.
  final DateTime? lastAttemptAt;

  /// Where the money goes; both null when nothing was chosen.
  final String? bankName;
  final String? accountLast4;
}

@immutable
class StaffRefundCounts {
  const StaffRefundCounts({
    required this.failed,
    required this.stale,
    required this.awaitingAccount,
  });

  factory StaffRefundCounts.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffRefundCounts(
      failed: j.integer('failed'),
      stale: j.integer('stale'),
      awaitingAccount: j.integer('awaitingAccount'),
    );
  }

  final int failed;
  final int stale;
  final int awaitingAccount;

  int of(StaffRefundTab tab) => switch (tab) {
    StaffRefundTab.failed => failed,
    StaffRefundTab.waiting => stale + awaitingAccount,
  };
}
