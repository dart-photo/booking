// lib/features/staff/reports/report_labels.dart
import 'package:flutter/widgets.dart' show IconData;

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_report.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// The icon and name of a kind of content.
(IconData, String) reportTypeLook(ReportTargetType type, AppLocalizations l) =>
    switch (type) {
      ReportTargetType.user => (AppIcons.profile, l.s2305_typeUser),
      ReportTargetType.post => (AppIcons.image, l.s2305_typePost),
      ReportTargetType.message => (AppIcons.chat, l.s2305_typeMessage),
      ReportTargetType.event => (AppIcons.event, l.s2305_typeEvent),
      ReportTargetType.job => (AppIcons.work, l.s2305_typeJob),
      ReportTargetType.recruitPost => (
        AppIcons.campaign,
        l.s2305_typeRecruitPost,
      ),
      ReportTargetType.spot => (AppIcons.place, l.s2305_typeSpot),
      ReportTargetType.unknown => (AppIcons.flag, l.s2305_typeUnknown),
    };

/// "Tin nhắn của Quang Studio", or the name the content has of its own.
String reportTitle(StaffReportRow row, AppLocalizations l) {
  final (_, type) = reportTypeLook(row.type, l);
  final own = row.snapshot.name;
  return switch (row.type) {
    ReportTargetType.post ||
    ReportTargetType.message => switch (row.ownerName ?? own) {
      final name? => l.s2305_typeOf(type, name),
      null => type,
    },
    ReportTargetType.user => own ?? row.ownerName ?? type,
    _ => own ?? type,
  };
}

/// A code this app does not know reads "Khác".
String violationReasonLabel(ViolationReason? reason, AppLocalizations l) =>
    switch (reason) {
      ViolationReason.scam => l.s2305_reasonScam,
      ViolationReason.harassment => l.s2305_reasonHarassment,
      ViolationReason.spam => l.s2305_reasonSpam,
      ViolationReason.inappropriate => l.s2305_reasonInappropriate,
      ViolationReason.stolenPhotos => l.s2305_reasonStolen,
      ViolationReason.impersonation => l.s2305_reasonImpersonation,
      ViolationReason.fakeAccount => l.s2305_reasonFake,
      ViolationReason.other || null => l.s2305_reasonOther,
    };

/// What [action] does to content of [type], in the words of its button.
String reportActionLabel(
  ReportAction action,
  ReportTargetType type,
  AppLocalizations l,
) => switch (action.lockDays) {
  final days? when type == ReportTargetType.user => l.s2305_lock(days),
  final days? => l.s2305_takedownLock(days),
  null when action == ReportAction.dismiss => l.s2305_dismissTitle,
  null => l.s2305_takedown,
};

/// The toast once [action] is done.
String reportDoneText(
  ReportAction action,
  ReportTargetType type,
  AppLocalizations l,
) => switch (action.lockDays) {
  final days? when type == ReportTargetType.user => l.s2305_doneLock(days),
  final days? => l.s2305_doneTakedownLock(days),
  null when action == ReportAction.dismiss => l.s2305_doneDismiss,
  null => l.s2305_doneTakedown,
};

/// `07/10 18:20`, Vietnamese time.
String reportTime(DateTime at) {
  final vn = toVn(at);
  return '${formatDayMonth(vn)} ${formatHm(vn)}';
}
