// lib/data/staff/staff_dispute.dart
import 'package:flutter/foundation.dart' show immutable;

import 'package:photobooking/data/disputes/dispute.dart'
    show DisputeOutcome, DisputeOutcomeKind, DisputeReason;
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_json.dart';

/// The tabs of S23.01; the name is the wire value of `tab`.
enum StaffDisputeTab { open, resolved }

/// Where the money of one milestone is.
enum StaffMilestoneState {
  held('held'),
  disputed('disputed'),
  released('released'),
  paidOut('paid_out'),
  refunded('refunded');

  const StaffMilestoneState(this.code);

  final String code;
}

/// One dispute of the queue, as staff see it.
@immutable
class StaffDispute {
  const StaffDispute({
    required this.id,
    required this.code,
    required this.title,
    required this.reason,
    required this.open,
    required this.ageHours,
    required this.overdue,
    required this.awaitingStaff,
    required this.providerSilent,
    this.resolvedAt,
  });

  factory StaffDispute.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffDispute(
      id: j.str('id'),
      code: j.str('code'),
      title: j.object('subject').str('title'),
      reason: DisputeReason.fromCode(j.str('reason')),
      open: j.str('status') == 'open',
      ageHours: j.integer('ageHours'),
      overdue: j.boolean('overdue'),
      awaitingStaff: j.boolean('awaitingStaff'),
      providerSilent: j.boolean('providerSilent'),
      resolvedAt: j.optTime('resolvedAt'),
    );
  }

  final String id;

  /// "K7Q2", as both parties see it.
  final String code;
  final String title;
  final DisputeReason reason;
  final bool open;

  /// Whole hours since it was opened, or that it took.
  final int ageHours;

  /// Open for more than 72 hours, by the server's clock.
  final bool overdue;
  final bool awaitingStaff;

  /// Not a word from the provider in 24 hours.
  final bool providerSilent;

  /// UTC.
  final DateTime? resolvedAt;
}

@immutable
class StaffDisputePage {
  const StaffDisputePage({required this.items, this.next});

  final List<StaffDispute> items;

  /// The `after` of the next page; null on the last one.
  final String? next;
}

@immutable
class StaffDisputeMilestone {
  const StaffDisputeMilestone({
    this.index,
    required this.amount,
    required this.state,
  });

  factory StaffDisputeMilestone.fromJson(Object? json) {
    final j = StaffJson(json);
    final state = j.str('state');
    return StaffDisputeMilestone(
      index: j.optInteger('index'),
      amount: j.integer('amount'),
      state:
          StaffMilestoneState.values
              .where((s) => s.code == state)
              .firstOrNull ??
          (throw const ApiException(200, ApiException.malformed)),
    );
  }

  /// 1 after the shoot, 2 after the delivery; null when the payment is one
  /// piece (a ticket).
  final int? index;

  /// Integer VND.
  final int amount;
  final StaffMilestoneState state;
}

/// One dispute with what staff read before they ask or decide. The booking
/// the server sends along is not read: the phone does not need it.
@immutable
class StaffDisputeDetail {
  const StaffDisputeDetail({
    required this.dispute,
    this.description,
    this.evidenceFileIds = const [],
    this.threadId,
    this.milestones = const [],
    this.alreadyRefunded = 0,
    this.customerName,
    this.providerName,
    this.outcome,
    this.awaitsSecondApproval = false,
  });

  factory StaffDisputeDetail.fromJson(Object? json) {
    final j = StaffJson(json);
    final parties = j.object('parties');
    return StaffDisputeDetail(
      dispute: StaffDispute.fromJson(json),
      description: j.optStr('description'),
      evidenceFileIds:
          j.optList(
            'evidenceFileIds',
            (id) => id is String
                ? id
                : throw const ApiException(200, ApiException.malformed),
          ) ??
          const [],
      threadId: j.optStr('threadId'),
      milestones: j.list('milestones', StaffDisputeMilestone.fromJson),
      alreadyRefunded: j.integer('alreadyRefunded'),
      customerName: parties.object('customer').optStr('displayName'),
      providerName: parties.optObject('provider')?.optStr('displayName'),
      outcome: switch (j.optObject('outcome')) {
        null => null,
        final o => DisputeOutcome(
          kind:
              DisputeOutcomeKind.values.asNameMap()[o.str('kind')] ??
              (throw const ApiException(200, ApiException.malformed)),
          refundPercent: o.integer('refundPercent'),
          refundAmount: o.integer('refundAmount'),
          releaseAmount: o.integer('releaseAmount'),
          note: o.str('note'),
          decidedAt: o.time('decidedAt'),
        ),
      },
      awaitsSecondApproval: j.optStr('pendingApprovalId') != null,
    );
  }

  final StaffDispute dispute;

  /// Null, like [threadId], when the role may not read it.
  final String? description;
  final List<String> evidenceFileIds;

  /// The support thread of both parties and staff, not their private chat.
  final String? threadId;
  final List<StaffDisputeMilestone> milestones;

  /// Integer VND, apart from what this dispute decided.
  final int alreadyRefunded;
  final String? customerName;
  final String? providerName;

  /// Null while open.
  final DisputeOutcome? outcome;

  /// Someone decided on the dashboard; a second person must agree.
  final bool awaitsSecondApproval;
}
