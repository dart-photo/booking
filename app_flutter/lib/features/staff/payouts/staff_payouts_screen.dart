// lib/features/staff/payouts/staff_payouts_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_payout.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/features/staff/payouts/staff_payout_text.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';
import 'package:photobooking/features/staff/widgets/staff_queue_view.dart';
import 'package:photobooking/features/staff/widgets/staff_row.dart';

String staffPayoutsPath([StaffPayoutTab? tab]) =>
    '$staffHomePath/${StaffQueue.payouts.name}'
    '${tab == null ? '' : '?tab=${tab.code}'}';

/// S23.02 "Chi trả": payouts that wait, are held or failed.
class StaffPayoutsScreen extends ConsumerStatefulWidget {
  const StaffPayoutsScreen({
    super.key,
    this.tab = StaffPayoutTab.needsApproval,
  });

  /// The tab of the link that opened it.
  final StaffPayoutTab tab;

  @override
  ConsumerState<StaffPayoutsScreen> createState() => _StaffPayoutsScreenState();
}

class _StaffPayoutsScreenState extends ConsumerState<StaffPayoutsScreen> {
  late StaffPayoutTab _tab = widget.tab;

  @override
  void didUpdateWidget(StaffPayoutsScreen old) {
    super.didUpdateWidget(old);
    if (widget.tab != old.tab) _tab = widget.tab;
  }

  Future<void> _open(StaffPayout payout) async {
    final held = await context.push<bool>(
      '${staffPayoutsPath()}/${Uri.encodeComponent(payout.id)}',
    );
    if (mounted && held == true) setState(() => _tab = StaffPayoutTab.onHold);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null) return const SizedBox.shrink();
    final feed = staffPayoutFeedProvider((uid: uid, tab: _tab));
    final counts = ref.watch(staffPayoutCountsProvider(uid)).value;
    return StaffQueueView<StaffPayoutTab, StaffPayout>(
      code: ScreenCodes.staffPayouts,
      title: l.s23_queuePayouts,
      tabs: {
        StaffPayoutTab.needsApproval: l.s2302_tabApproval,
        StaffPayoutTab.onHold: l.s2302_tabHold,
        StaffPayoutTab.failed: l.s2302_tabFailed,
      },
      tab: _tab,
      countOf: (tab) => counts?.of(tab),
      onTab: (tab) => setState(() => _tab = tab),
      feed: ref.watch(feed),
      onRefresh: () {
        ref.invalidate(staffPayoutCountsProvider(uid));
        ref.invalidate(feed);
        return ref.read(feed.future);
      },
      onMore: () => unawaited(ref.read(feed.notifier).loadMore()),
      emptyTitle: switch (_tab) {
        StaffPayoutTab.needsApproval => l.s2302_emptyApproval,
        StaffPayoutTab.onHold => l.s2302_emptyHold,
        StaffPayoutTab.failed => l.s2302_emptyFailed,
      },
      dashboardBody: l.s2302_dashboard,
      row: (context, payout) => StaffRow(
        key: Key('staff-payout-${payout.id}'),
        icon: AppIcons.wallet,
        alert: _tab == StaffPayoutTab.failed,
        title: l.s23_nameAmount(
          payout.payeeName ?? l.s2302_noName,
          formatMoney(payout.amount),
        ),
        lines: [
          if (staffPayoutFlags(l, payout) case final flags
              when flags.isNotEmpty)
            flags.join(' · '),
          ?staffPayoutAccount(l, payout),
        ],
        // The targets of the dashboard.
        trailing: OverdueLabel(
          since: payout.createdAt,
          lateAfter: switch (_tab) {
            StaffPayoutTab.needsApproval => const Duration(hours: 24),
            StaffPayoutTab.onHold => const Duration(hours: 72),
            StaffPayoutTab.failed => null,
          },
        ),
        onTap: () => unawaited(_open(payout)),
      ),
    );
  }
}
