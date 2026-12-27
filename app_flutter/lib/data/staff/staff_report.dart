// lib/data/staff/staff_report.dart
import 'package:flutter/foundation.dart' show immutable;

import 'package:photobooking/data/staff/staff_json.dart';

/// What was reported (S23.05).
enum ReportTargetType {
  user('user'),
  post('post'),
  message('message'),
  event('event'),
  job('job'),
  recruitPost('recruit_post'),
  spot('spot'),

  /// A kind this app does not know yet: shown, never acted on.
  unknown('');

  const ReportTargetType(this.code);

  final String code;

  static ReportTargetType fromCode(String code) =>
      values.firstWhere((t) => t.code == code, orElse: () => unknown);
}

enum StaffReportTab { open, handled }

/// Why an account is locked; the reasons of a report are a subset.
enum ViolationReason {
  scam('scam'),
  harassment('harassment'),
  spam('spam'),
  inappropriate('inappropriate'),
  stolenPhotos('stolen_photos'),
  impersonation('impersonation'),
  fakeAccount('fake_account'),
  other('other');

  const ViolationReason(this.code);

  final String code;

  static ViolationReason? fromCode(String? code) =>
      values.where((r) => r.code == code).firstOrNull;
}

/// The reported content: a name, an excerpt, a public photo; any may be
/// missing.
@immutable
class ReportContent {
  const ReportContent({this.name, this.excerpt, this.imageUrl});

  factory ReportContent.fromJson(Object? json) {
    final j = StaffJson(json);
    return ReportContent(
      name: j.optStr('name'),
      excerpt: j.optStr('excerpt'),
      imageUrl: j.optStr('imageUrl'),
    );
  }

  final String? name;
  final String? excerpt;
  final String? imageUrl;
}

/// One reported content, with everyone who reported it.
@immutable
class StaffReportRow {
  const StaffReportRow({
    required this.targetKey,
    required this.type,
    required this.ownerName,
    required this.reporterCount,
    required this.topReason,
    required this.priority,
    required this.overdue,
    required this.tab,
    required this.firstAt,
    required this.openSince,
    required this.decidedAt,
    required this.staffNote,
    required this.snapshot,
  });

  factory StaffReportRow.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffReportRow(
      targetKey: j.str('targetKey'),
      type: ReportTargetType.fromCode(j.str('targetType')),
      ownerName: j.optStr('ownerName'),
      reporterCount: j.integer('reporterCount'),
      topReason: j.optStr('topReason'),
      priority: j.boolean('priority'),
      overdue: j.boolean('overdue'),
      tab: j.str('status') == StaffReportTab.open.name
          ? StaffReportTab.open
          : StaffReportTab.handled,
      firstAt: j.time('firstAt'),
      openSince: j.optTime('openSince'),
      decidedAt: j.optTime('decidedAt'),
      staffNote: j.optStr('staffNote'),
      snapshot: ReportContent.fromJson(j.object('snapshot')),
    );
  }

  /// `<type>:<id>`, or `message:<chatId>~<id>`.
  final String targetKey;
  final ReportTargetType type;
  final String? ownerName;
  final int reporterCount;

  /// The code most people gave; may be one this app does not know.
  final String? topReason;

  /// Three reporters or more, or a scam.
  final bool priority;
  final bool overdue;
  final StaffReportTab tab;

  /// UTC, like every time here.
  final DateTime firstAt;

  /// The oldest open report; null once handled.
  final DateTime? openSince;
  final DateTime? decidedAt;
  final String? staffNote;

  /// The content as it was at the first report.
  final ReportContent snapshot;
}

@immutable
class StaffReportPage {
  const StaffReportPage({required this.items, this.next});

  factory StaffReportPage.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffReportPage(
      items: j.list('items', StaffReportRow.fromJson),
      next: j.optStr('next'),
    );
  }

  /// In the server's order: overdue priority work first.
  final List<StaffReportRow> items;
  final String? next;
}

@immutable
class ReportOwner {
  const ReportOwner({
    required this.name,
    required this.ageDays,
    required this.verified,
    required this.priorActions,
    required this.locked,
    required this.lockedUntil,
  });

  factory ReportOwner.fromJson(Object? json) {
    final j = StaffJson(json);
    final moderation = j.object('moderation');
    return ReportOwner(
      name: j.str('name'),
      ageDays: j.integer('ageDays'),
      verified: j.boolean('verified'),
      priorActions: j.integer('priorActions'),
      locked: moderation.str('status') != 'active',
      lockedUntil: moderation.optTime('until'),
    );
  }

  final String name;
  final int ageDays;
  final bool verified;

  /// How many times the account was dealt with before.
  final int priorActions;
  final bool locked;

  /// Null when the lock has no end.
  final DateTime? lockedUntil;
}

/// One person's report of the content.
@immutable
class ReportEntry {
  const ReportEntry({
    required this.reporterName,
    required this.newAccount,
    required this.reason,
    required this.text,
    required this.at,
  });

  factory ReportEntry.fromJson(Object? json) {
    final j = StaffJson(json);
    return ReportEntry(
      reporterName: j.optStr('reporterName'),
      newAccount: j.boolean('newAccount'),
      reason: j.str('reason'),
      text: j.optStr('text'),
      at: j.time('at'),
    );
  }

  final String? reporterName;

  /// Younger than 7 days: a sign of reports made in bulk.
  final bool newAccount;
  final String reason;
  final String? text;
  final DateTime at;
}

@immutable
class StaffReportDetail {
  const StaffReportDetail({
    required this.group,
    required this.current,
    required this.owner,
    required this.reports,
  });

  factory StaffReportDetail.fromJson(Object? json) {
    final j = StaffJson(json);
    final current = j.object('current');
    return StaffReportDetail(
      group: StaffReportRow.fromJson(j.object('group')),
      current: current.boolean('deleted')
          ? null
          : ReportContent.fromJson(current),
      owner: j.optObjectAs('owner', ReportOwner.fromJson),
      reports: j.list('reports', ReportEntry.fromJson),
    );
  }

  final StaffReportRow group;

  /// The content now; null once it is gone.
  final ReportContent? current;

  /// Null when nobody is named or the account is gone.
  final ReportOwner? owner;
  final List<ReportEntry> reports;
}

/// One message around a reported one. [body] is only for a text or system
/// message: what the others hold is not text to show.
@immutable
class ReportContextMessage {
  const ReportContextMessage({
    required this.id,
    required this.senderName,
    required this.kind,
    required this.body,
    required this.at,
    required this.deleted,
    required this.reported,
  });

  factory ReportContextMessage.fromJson(Object? json) {
    final j = StaffJson(json);
    return ReportContextMessage(
      id: j.str('id'),
      senderName: j.optStr('senderName'),
      kind: j.str('type'),
      body: j.optStr('body'),
      at: j.time('createdAt'),
      deleted: j.boolean('deleted'),
      reported: j.boolean('reported'),
    );
  }

  final String id;
  final String? senderName;

  /// `text`, `image`, `location` or `system`.
  final String kind;
  final String? body;
  final DateTime at;
  final bool deleted;
  final bool reported;
}

/// What the phone may decide. Locking an account for good is dashboard work
/// and has no value here.
enum ReportAction {
  dismiss,
  takedown,
  takedownD7(lockDays: 7),
  takedownD30(lockDays: 30);

  const ReportAction({this.lockDays});

  /// How long the owner is locked; null when they are not.
  final int? lockDays;

  bool get locksOwner => lockDays != null;
}

/// What the phone offers for [d], mildest first. The server refuses the rest:
/// an event is cancelled in event management, a user is dealt with only by a
/// lock, and a lock needs an owner.
Set<ReportAction> reportActionsOf(
  StaffReportDetail d,
) => switch (d.group.type) {
  ReportTargetType.post ||
  ReportTargetType.message ||
  ReportTargetType.job ||
  ReportTargetType.recruitPost => {
    ReportAction.dismiss,
    ReportAction.takedown,
    if (d.owner != null) ...{ReportAction.takedownD7, ReportAction.takedownD30},
  },
  ReportTargetType.spot => const {ReportAction.dismiss, ReportAction.takedown},
  ReportTargetType.user => const {
    ReportAction.dismiss,
    ReportAction.takedownD7,
    ReportAction.takedownD30,
  },
  ReportTargetType.event => const {ReportAction.dismiss},
  ReportTargetType.unknown => const {},
};

/// The open report to show after [handled]: the one that followed it in
/// [before] (the list the user came from) and is still in [fresh], else the
/// first of [fresh]; null when no other is open.
StaffReportRow? nextOpenReport({
  required String handled,
  required List<StaffReportRow> before,
  required List<StaffReportRow> fresh,
}) {
  final open = {
    for (final row in fresh)
      if (row.targetKey != handled) row.targetKey: row,
  };
  final after = before.skipWhile((r) => r.targetKey != handled).skip(1);
  for (final row in after) {
    if (open[row.targetKey] case final next?) return next;
  }
  return open.values.firstOrNull;
}
