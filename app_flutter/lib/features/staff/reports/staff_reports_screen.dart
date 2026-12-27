// lib/features/staff/reports/staff_reports_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/data/staff/staff_report.dart';
import 'package:photobooking/data/staff/staff_report_repository.dart';
import 'package:photobooking/features/staff/reports/report_labels.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

/// S23.05 on the phone.
final staffReportsPath = '$staffHomePath/${StaffQueue.reports.name}';

/// A target key holds `:` and `~`, and ids the app does not control.
String staffReportPath(String targetKey) =>
    '$staffReportsPath/${Uri.encodeComponent(targetKey)}';

/// The server's rule for overdue (staff-moderation.md §2.2).
Duration reportLateAfter(StaffReportRow row) =>
    row.overdue ? Duration.zero : Duration(hours: row.priority ? 24 : 72);

/// S23.05 "Báo cáo": one row per reported content, in the server's order.
class StaffReportsScreen extends ConsumerWidget {
  const StaffReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    return uid == null
        ? const SizedBox.shrink()
        : _StaffReports(key: ValueKey(uid), uid: uid);
  }
}

class _StaffReports extends ConsumerStatefulWidget {
  const _StaffReports({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<_StaffReports> createState() => _StaffReportsState();
}

class _StaffReportsState extends ConsumerState<_StaffReports> {
  StaffReportTab _tab = StaffReportTab.open;

  late final _overview = staffOverviewProvider(widget.uid);

  AsyncNotifierProvider<StaffReportsController, StaffReportList> get _list =>
      staffReportsProvider((uid: widget.uid, tab: _tab));

  Future<void> _refresh() async {
    ref
      ..invalidate(_list)
      ..invalidate(_overview);
    try {
      await ref.read(_list.future);
    } on Object {
      // Shown from the provider's state.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final list = ref.watch(_list);
    // The number is the card of S23.09; without it the tab has none.
    final open = ref
        .watch(_overview)
        .value
        ?.cards
        .where((c) => c.id == 'reports_open' && !c.failed)
        .firstOrNull
        ?.open;
    return StaffScaffold(
      code: ScreenCodes.staffReports,
      title: l.s23_queueReports,
      error: list.error ?? list.value?.moreError,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s1,
              AppSpace.s4,
              AppSpace.s2,
            ),
            child: SegmentedTabs<StaffReportTab>(
              value: _tab,
              onChanged: (tab) => setState(() => _tab = tab),
              options: [
                SegmentOption(
                  value: StaffReportTab.open,
                  label: open == null
                      ? l.s2305_tabOpen
                      : l.s2305_tabOpenCount(open),
                ),
                SegmentOption(
                  value: StaffReportTab.handled,
                  label: l.s2305_tabHandled,
                ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<StaffReportList>(
              key: ValueKey(_tab),
              value: quietOffline(list),
              onRetry: () => unawaited(_refresh()),
              skeleton: (_) => const _ListSkeleton(),
              data: (context, list) => RefreshIndicator(
                onRefresh: _refresh,
                child: list.items.isEmpty
                    ? _Empty(tab: _tab)
                    : _Rows(
                        list: list,
                        onMore: () =>
                            unawaited(ref.read(_list.notifier).more()),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

const _pagePadding = EdgeInsets.fromLTRB(
  AppSpace.s4,
  0,
  AppSpace.s4,
  AppSpace.s6,
);

/// Scrolls, so an empty tab can still be pulled to refresh.
class _Empty extends StatelessWidget {
  const _Empty({required this.tab});

  final StaffReportTab tab;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: _pagePadding,
    children: [
      EmptyState(
        title: tab == StaffReportTab.open
            ? context.l10n.s2305_emptyOpen
            : context.l10n.s2305_emptyHandled,
      ),
    ],
  );
}

class _Rows extends StatelessWidget {
  const _Rows({required this.list, required this.onMore});

  final StaffReportList list;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final hasMore = list.next != null;
    final failed = list.moreError;
    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: _pagePadding,
      itemCount: list.items.length + (hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        if (i < list.items.length) {
          final row = list.items[i];
          return _ReportRow(row, key: ValueKey(row.targetKey));
        }
        return Padding(
          padding: const EdgeInsets.only(top: AppSpace.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Offline has the banner.
              if (failed != null &&
                  staffFailureOf(failed) != StaffFailure.offline)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s2),
                  child: Text(
                    errorMessage(failed, l),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              AppButton.outline(
                l.s2305_more,
                key: const Key('reports-more'),
                loading: list.loadingMore,
                onPressed: onMore,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// One content (mock `.nrow`): what and whose, its excerpt, how many people
/// reported it and why most of them did, and how long it has waited.
class _ReportRow extends StatelessWidget {
  const _ReportRow(this.row, {super.key});

  final StaffReportRow row;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (icon, type) = reportTypeLook(row.type, l);
    final title = reportTitle(row, l);
    final excerpt = row.snapshot.excerpt;
    final urgent = row.priority && row.tab == StaffReportTab.open;
    final time = switch (row) {
      StaffReportRow(tab: StaffReportTab.open, :final openSince?) =>
        OverdueLabel(since: openSince, lateAfter: reportLateAfter(row)),
      StaffReportRow(tab: StaffReportTab.handled, :final decidedAt?) => Text(
        l.s2305_handledOn(formatDayMonth(toVn(decidedAt))),
        style: theme.textTheme.bodySmall,
      ),
      _ => null,
    };
    // Large text leaves no room for the time at the side.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(
          onTap: () => context.push(staffReportPath(row.targetKey)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpace.s12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: urgent
                          ? scheme.error
                          : scheme.surfaceContainerHighest,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.s2),
                      child: AppIcon(
                        icon,
                        size: AppIconSize.sm,
                        color: urgent
                            ? scheme.onError
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The kind is always said, not only drawn.
                        if (!title.startsWith(type))
                          Text(type, style: theme.textTheme.bodySmall),
                        Text(title, style: theme.textTheme.titleSmall),
                        if (excerpt != null && excerpt != title)
                          Text(
                            excerpt,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        Text(
                          row.topReason == null
                              ? l.s2305_reporters(row.reporterCount)
                              : l.s2305_summary(
                                  row.reporterCount,
                                  violationReasonLabel(
                                    ViolationReason.fromCode(row.topReason),
                                    l,
                                  ),
                                ),
                          style: theme.textTheme.bodySmall,
                        ),
                        if (stacked) ?time,
                      ],
                    ),
                  ),
                  if (!stacked && time != null) ...[
                    const SizedBox(width: AppSpace.s3),
                    time,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  const _ListSkeleton();

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: AppSkeletonScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: _pagePadding,
        children: [
          for (var i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
              child: Row(
                children: [
                  AppSkeleton.circle(size: 36),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppSkeleton.line(widthFactor: 0.7),
                        const SizedBox(height: AppSpace.s2),
                        AppSkeleton.line(widthFactor: 0.5),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
