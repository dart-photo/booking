// lib/features/staff/refunds/staff_refund_text.dart
import 'package:photobooking/data/staff/staff_refund.dart';
import 'package:photobooking/features/staff/widgets/staff_item_view.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Where the money is now, in the words to tell the customer.
String staffRefundState(AppLocalizations l, StaffRefund refund) =>
    switch (refund.status) {
      StaffRefundStatus.awaitingAccount => l.s2303_awaiting,
      StaffRefundStatus.pending => l.s2303_pending,
      StaffRefundStatus.done => l.s2303_done,
      StaffRefundStatus.failed => switch (refund.failureReason) {
        final code? => staffGatewayFailureText(l, code),
        null => l.s2303_failed,
      },
      null => l.s2302_statusOther,
    };

String? staffRefundSubject(AppLocalizations l, StaffRefund refund) =>
    switch (refund.subject) {
      StaffRefundSubject.booking => l.s2303_subjectBooking,
      StaffRefundSubject.ticket => l.s2303_subjectTicket,
      StaffRefundSubject.instant => l.s2303_subjectInstant,
      StaffRefundSubject.transfer => l.s2303_subjectTransfer,
      StaffRefundSubject.verification => l.s2303_subjectVerification,
      null => null,
    };

/// A code of the system in words; anything else is what someone wrote.
String staffRefundReason(AppLocalizations l, StaffRefund refund) =>
    switch (refund.reason) {
      null => l.s2303_noReason,
      'overpaid_excess' => l.s2303_reasonOverpaid,
      'underpaid_expired' => l.s2303_reasonUnderpaid,
      'late_transfer' => l.s2303_reasonLate,
      'extra_transfer' => l.s2303_reasonExtra,
      'late_payment_draft_expired' => l.s2303_reasonDraft,
      'provider_not_accepting' => l.s2303_reasonProvider,
      'unmatched_transfer' => l.s2303_reasonUnmatched,
      final written => written,
    };
