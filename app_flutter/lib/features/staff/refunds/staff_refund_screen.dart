// lib/features/staff/refunds/staff_refund_screen.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/data/staff/staff_refund.dart';
import 'package:photobooking/features/staff/refunds/staff_refund_text.dart';
import 'package:photobooking/features/staff/widgets/dashboard_only_card.dart';
import 'package:photobooking/features/staff/widgets/staff_item_view.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// One refund of S23.03. Nothing to press.
class StaffRefundScreen extends ConsumerWidget {
  const StaffRefundScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null) return const SizedBox.shrink();
    final provider = staffRefundProvider((uid: uid, id: id));
    return StaffItemView<StaffRefundDetail>(
      code: ScreenCodes.staffManualRefunds,
      title: l.s23_queueRefunds,
      item: ref.watch(provider),
      onRefresh: () {
        ref.invalidate(provider);
        return ref.read(provider.future);
      },
      children: (context, detail) => _content(l, detail),
    );
  }
}

List<Widget> _content(AppLocalizations l, StaffRefundDetail detail) {
  final refund = detail.refund;
  final subject = staffRefundSubject(l, refund);
  return [
    StaffItemHeading(
      name: refund.customerName ?? l.s2303_noName,
      amount: refund.amount,
    ),
    KeyValueBox(
      rows: [
        KeyValueRow(
          label: l.s23_status,
          value: staffRefundState(l, refund),
          note: switch (refund.failureReason) {
            final code? => l.s23_code(code),
            null => null,
          },
        ),
        KeyValueRow(
          label: l.s2303_amount,
          value: formatMoney(refund.amount),
          note: refund.percent > 0 ? l.s2303_percent(refund.percent) : null,
        ),
        if (subject != null)
          KeyValueRow(label: l.s2303_subject, value: subject),
        KeyValueRow(label: l.s2303_reason, value: staffRefundReason(l, refund)),
        KeyValueRow(
          label: l.s2303_destination,
          value:
              staffAccountText(l, detail.bankName, detail.accountLast4) ??
              l.s2303_noDestination,
        ),
        KeyValueRow(
          label: l.s23_createdAt,
          value: staffDateTime(l, refund.createdAt),
        ),
        KeyValueRow(
          label: l.s2303_attempts,
          value: l.s2303_attemptCount(detail.attempts),
        ),
        if (detail.lastAttemptAt case final at?)
          KeyValueRow(label: l.s2303_lastAttempt, value: staffDateTime(l, at)),
      ],
    ),
    DashboardOnlyCard(body: l.s2303_dashboard),
  ];
}
