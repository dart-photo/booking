// lib/features/staff/inbox/staff_thread_text.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/disputes/dispute.dart' show disputeCode;
import 'package:photobooking/data/staff/staff_support.dart';
import 'package:photobooking/data/support/support_thread.dart'
    show SupportSenderRole;
import 'package:photobooking/l10n/app_localizations.dart';

/// Whose conversation it is: the person, or the dispute's code.
String staffThreadName(AppLocalizations l, StaffThread thread) {
  final disputeId = thread.disputeId;
  if (thread.isDispute && disputeId != null) {
    return l.s2306_disputeName(disputeCode(disputeId));
  }
  final name = thread.ownerName?.trim() ?? '';
  return name.isEmpty ? l.s2306_noName : name;
}

String? staffSenderRole(AppLocalizations l, SupportSenderRole? role) =>
    switch (role) {
      SupportSenderRole.customer => l.s2306_customer,
      SupportSenderRole.provider => l.s2306_provider,
      _ => null,
    };

String staffThreadKind(AppLocalizations l, StaffThread thread) =>
    thread.isDispute ? l.s2306_dispute : l.s2306_help;

/// "09:38" today, else "24/12 09:38", Vietnamese time.
String staffMessageTime(DateTime at, DateTime now) {
  final time = formatHm(toVn(at));
  return vnDaysBetween(at, now) == 0
      ? time
      : '${formatDayMonth(toVn(at))} $time';
}
