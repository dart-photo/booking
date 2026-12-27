// lib/features/staff/disputes/staff_disputes_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_dispute.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/features/disputes/dispute_entry.dart'
    show disputeReasonLabel;
import 'package:photobooking/features/staff/disputes/staff_dispute_badges.dart';
import 'package:photobooking/features/staff/disputes/staff_disputes_controller.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/staff_failure_text.dart';
import 'package:photobooking/features/staff/widgets/staff_next_page.dart';
import 'package:photobooking/features/staff/widgets/staff_polling.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

/// How often S23.01 reads the list again while it is on screen.
const staffDisputesRefreshEvery = Duration(seconds: 60);

/// S23.01 "Khiếu nại": the oldest open dispute first. Lives inside
/// `StaffGate`, which removes it when the access is not open.
class StaffDisputesScreen extends ConsumerWidget {
  const StaffDisputesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    return uid == null
        ? const SizedBox.shrink()
        : _Disputes(key: ValueKey(uid), uid: uid);
  }
}

class _Disputes extends ConsumerStatefulWidget {
  const _Disputes({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<_Disputes> createState() => _DisputesState();
}

class _DisputesState extends ConsumerState<_Disputes>
    with StaffPolling<_Disputes> {
  late final _provider = staffDisputesProvider(widget.uid);

  StaffDisputesController get _controller => ref.read(_provider.notifier);

  @override
  Duration get pollEvery => staffDisputesRefreshEvery;

  @override
  DateTime? get lastReadAt => ref.read(_provider).readAt;

  @override
  Future<void> poll() => _controller.refresh();

  Future<void> _pull() async {
    await _controller.refresh();
    if (!mounted) return;
    final error = ref.read(_provider).error;
    final text = error == null
        ? null
        : staffFailureText(context.l10n, staffFailureOf(error));
    if (text == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _open(StaffDispute dispute) async {
    await context.push<void>(
      '$staffHomePath/${StaffQueue.disputes.name}/'
      '${Uri.encodeComponent(dispute.id)}',
    );
    // It may have been answered there.
    if (mounted) unawaited(_controller.refresh());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(_provider);
    final openCount = state.openCount;
    final rows = state.rows;
    final error = state.error;
    return StaffScaffold(
      code: ScreenCodes.staffDisputes,
      title: l.s23_queueDisputes,
      error: error,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s4,
              vertical: AppSpace.s2,
            ),
            child: SegmentedTabs<StaffDisputeTab>(
              value: state.tab,
              onChanged: _controller.show,
              options: [
                SegmentOption(
                  value: StaffDisputeTab.open,
                  label: openCount == null
                      ? l.s2301_tabOpen
                      : l.s2301_tabOpenCount(openCount),
                ),
                SegmentOption(
                  value: StaffDisputeTab.resolved,
                  label: l.s2301_tabResolved,
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<List<StaffDispute>>(
              key: ValueKey(state.tab),
              value: rows != null
                  ? AsyncData(rows)
                  : error != null
                  ? AsyncError(error, StackTrace.empty)
                  : const AsyncLoading(),
              skeleton: (_) => const _Skeleton(),
              onRetry: () => unawaited(_controller.refresh()),
              data: (context, rows) => RefreshIndicator(
                onRefresh: _pull,
                child: rows.isEmpty
                    ? _Empty(tab: state.tab)
                    : _list(rows, state),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(List<StaffDispute> rows, StaffDisputesState state) =>
      ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: AppSpace.s6),
        itemCount: rows.length + (state.next == null ? 0 : 1),
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, i) => i == rows.length
            ? StaffNextPage(
                key: ValueKey(state.next),
                failed: state.error != null,
                onLoad: () => unawaited(_controller.loadMore()),
              )
            : _DisputeRow(
                rows[i],
                key: Key('staff-dispute-${rows[i].id}'),
                onTap: () => unawaited(_open(rows[i])),
              ),
      );
}

class _DisputeRow extends StatelessWidget {
  const _DisputeRow(this.dispute, {super.key, required this.onTap});

  final StaffDispute dispute;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s4,
              vertical: AppSpace.s3,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s1,
              children: [
                StaffDisputeBadges(dispute),
                Text(
                  dispute.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall,
                ),
                Text(
                  '#${dispute.code} · '
                  '${disputeReasonLabel(context.l10n, dispute.reason)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.tab});

  final StaffDisputeTab tab;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Scrolls, so that it can be pulled to refresh.
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverFillRemaining(
          child: EmptyState(
            title: switch (tab) {
              StaffDisputeTab.open => l.s2301_emptyOpen,
              StaffDisputeTab.resolved => l.s2301_emptyResolved,
            },
          ),
        ),
      ],
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: AppSkeletonScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        children: [for (var i = 0; i < 6; i++) ConversationRow.skeleton()],
      ),
    ),
  );
}
