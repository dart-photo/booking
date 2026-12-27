// lib/features/staff/payouts/staff_payout_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_payout.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/features/staff/payouts/hold_payout_sheet.dart';
import 'package:photobooking/features/staff/payouts/staff_payout_text.dart';
import 'package:photobooking/features/staff/payouts/staff_payouts_screen.dart';
import 'package:photobooking/features/staff/widgets/dashboard_only_card.dart';
import 'package:photobooking/features/staff/widgets/staff_item_view.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// One payout of S23.02: what it is made of, and "Tạm giữ" while the money
/// has not left. Pops true once it is held.
class StaffPayoutScreen extends ConsumerWidget {
  const StaffPayoutScreen({super.key, required this.id});

  final String id;

  Future<void> _hold(
    BuildContext context,
    WidgetRef ref,
    StaffItemKey key,
    StaffPayout payout,
  ) async {
    final outcome = await showHoldPayoutSheet(context, payout);
    if (outcome == null || !context.mounted) return;
    final l = context.l10n;
    // Either way the lists are out of date.
    ref.invalidate(staffPayoutFeedProvider);
    ref.invalidate(staffPayoutCountsProvider(key.uid));
    ref.invalidate(staffPayoutProvider(key));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (outcome) {
          HoldPayoutOutcome.held => l.s2302_held,
          HoldPayoutOutcome.changed => l.s2302_changed,
        }),
      ),
    );
    if (outcome == HoldPayoutOutcome.changed) return;
    // Pushed: whoever did it shows the next step. Opened by a link: nobody
    // waits for the answer.
    final top = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .matches
        .last;
    top is ImperativeRouteMatch
        ? context.pop(true)
        : context.go(staffPayoutsPath(StaffPayoutTab.onHold));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null) return const SizedBox.shrink();
    final key = (uid: uid, id: id);
    final provider = staffPayoutProvider(key);
    final detail = ref.watch(provider);
    final last = detail.value;
    final offline =
        detail.error != null &&
        staffFailureOf(detail.error!) == StaffFailure.offline;
    return StaffItemView<StaffPayoutDetail>(
      code: ScreenCodes.staffPayouts,
      title: l.s23_queuePayouts,
      item: detail,
      onRefresh: () {
        ref.invalidate(provider);
        return ref.read(provider.future);
      },
      footer: last != null && (last.status?.canHold ?? false)
          ? AppButton.outline(
              l.s2302_hold,
              key: const Key('staff-hold'),
              // What is on screen may be old while it is read again.
              onPressed: offline || detail.isLoading
                  ? null
                  : () => unawaited(_hold(context, ref, key, last.payout)),
            )
          : null,
      children: (context, detail) => _content(l, detail),
    );
  }
}

List<Widget> _content(AppLocalizations l, StaffPayoutDetail detail) {
  final payout = detail.payout;
  final flags = staffPayoutFlags(l, payout);
  final account = staffPayoutAccount(l, payout);
  return [
    StaffItemHeading(
      name: payout.payeeName ?? l.s2302_noName,
      amount: payout.amount,
    ),
    KeyValueBox(
      rows: [
        KeyValueRow(
          label: l.s23_status,
          value: switch (detail.status) {
            StaffPayoutStatus.pending => l.s2302_statusPending,
            StaffPayoutStatus.needsApproval => l.s2302_statusApproval,
            StaffPayoutStatus.onHold => l.s2302_statusHold,
            StaffPayoutStatus.processing => l.s2302_statusProcessing,
            StaffPayoutStatus.paid => l.s2302_statusPaid,
            StaffPayoutStatus.failed => l.s2302_statusFailed,
            null => l.s2302_statusOther,
          },
        ),
        if (detail.holdReason case final reason?)
          KeyValueRow(
            label: l.s2302_holdReason,
            value: switch (reason) {
              'repeated_failure' => l.s2302_holdFailures,
              'account_banned' => l.s2302_holdAccount,
              _ => reason,
            },
          ),
        if (detail.failureReason case final code?)
          KeyValueRow(
            label: l.s2302_failure,
            value: staffGatewayFailureText(l, code),
            note: l.s23_code(code),
          ),
        if (account != null)
          KeyValueRow(label: l.s2302_account, value: account),
        if (flags.isNotEmpty)
          KeyValueRow(label: l.s2302_flags, value: flags.join(' · ')),
        KeyValueRow(
          label: l.s23_createdAt,
          value: staffDateTime(l, payout.createdAt),
        ),
      ],
    ),
    _Heading(l.s2302_items(detail.items.length)),
    KeyValueBox(
      rows: [
        for (final (i, item) in detail.items.indexed)
          KeyValueRow(
            label: l.s2302_item(i + 1),
            value: formatMoney(item.net),
            note: [
              l.s2302_gross(formatMoney(item.amount)),
              if (item.fee > 0) l.s2302_fee(formatMoney(item.fee)),
              if (item.tax > 0) l.s2302_tax(formatMoney(item.tax)),
              if (item.discount > 0) l.s2302_reward(formatMoney(item.discount)),
            ].join(' · '),
          ),
        KeyValueRow(label: l.s2302_total, value: formatMoney(detail.total)),
        if (detail.fee > 0)
          KeyValueRow(
            label: l.s2302_totalFee,
            value: formatMoneyOff(detail.fee),
          ),
        KeyValueRow(
          label: l.s2302_totalTax,
          value: detail.tax > 0
              ? formatMoneyOff(detail.tax)
              : formatMoney(detail.tax),
        ),
        KeyValueRow(label: l.s2302_totalNet, value: formatMoney(payout.amount)),
      ],
    ),
    DashboardOnlyCard(body: l.s2302_dashboard),
  ];
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(text, style: Theme.of(context).textTheme.titleSmall),
  );
}
