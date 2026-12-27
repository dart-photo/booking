// lib/features/staff/refunds/staff_refunds_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/data/staff/staff_refund.dart';
import 'package:photobooking/features/staff/refunds/staff_refund_text.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';
import 'package:photobooking/features/staff/widgets/staff_queue_view.dart';
import 'package:photobooking/features/staff/widgets/staff_row.dart';

/// S23.03 "Hoàn tiền": what is stuck, to answer "tiền của tôi đâu". Read only.
class StaffRefundsScreen extends ConsumerStatefulWidget {
  const StaffRefundsScreen({super.key});

  @override
  ConsumerState<StaffRefundsScreen> createState() => _StaffRefundsScreenState();
}

class _StaffRefundsScreenState extends ConsumerState<StaffRefundsScreen> {
  StaffRefundTab _tab = StaffRefundTab.failed;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null) return const SizedBox.shrink();
    final feed = staffRefundFeedProvider((uid: uid, tab: _tab));
    final counts = ref.watch(staffRefundCountsProvider(uid)).value;
    return StaffQueueView<StaffRefundTab, StaffRefund>(
      code: ScreenCodes.staffManualRefunds,
      title: l.s23_queueRefunds,
      tabs: {
        StaffRefundTab.failed: l.s2303_tabFailed,
        StaffRefundTab.waiting: l.s2303_tabWaiting,
      },
      tab: _tab,
      countOf: (tab) => counts?.of(tab),
      onTab: (tab) => setState(() => _tab = tab),
      feed: ref.watch(feed),
      onRefresh: () {
        ref.invalidate(staffRefundCountsProvider(uid));
        ref.invalidate(feed);
        return ref.read(feed.future);
      },
      onMore: () => unawaited(ref.read(feed.notifier).loadMore()),
      emptyTitle: switch (_tab) {
        StaffRefundTab.failed => l.s2303_emptyFailed,
        StaffRefundTab.waiting => l.s2303_emptyWaiting,
      },
      dashboardBody: l.s2303_dashboard,
      row: (context, refund) => StaffRow(
        key: Key('staff-refund-${refund.id}'),
        icon: _tab == StaffRefundTab.failed
            ? AppIcons.error
            : AppIcons.schedule,
        alert: _tab == StaffRefundTab.failed,
        title: l.s23_nameAmount(
          refund.customerName ?? l.s2303_noName,
          formatMoney(refund.amount),
        ),
        lines: [
          [
            staffRefundState(l, refund),
            ?staffRefundSubject(l, refund),
          ].join(' · '),
        ],
        // Only a failed refund has a target on the dashboard.
        trailing: OverdueLabel(
          since: refund.createdAt,
          lateAfter: _tab == StaffRefundTab.failed
              ? const Duration(hours: 24)
              : null,
        ),
        onTap: () => unawaited(
          context.push(
            '$staffHomePath/${StaffQueue.refunds.name}/'
            '${Uri.encodeComponent(refund.id)}',
          ),
        ),
      ),
    );
  }
}
