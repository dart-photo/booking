// lib/features/staff/widgets/staff_queue_view.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_feed.dart';
import 'package:photobooking/features/staff/widgets/dashboard_only_card.dart';
import 'package:photobooking/features/staff/widgets/staff_error_text.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

/// The frame of a staff queue (S23.02 to S23.04): tabs with counts, the rows,
/// "Xem thêm", and what is left for the dashboard.
class StaffQueueView<K, T> extends StatelessWidget {
  const StaffQueueView({
    super.key,
    required this.code,
    required this.title,
    required this.tabs,
    required this.tab,
    required this.countOf,
    required this.onTab,
    required this.feed,
    required this.onRefresh,
    required this.onMore,
    required this.emptyTitle,
    required this.dashboardBody,
    required this.row,
  });

  final String code;
  final String title;
  final Map<K, String> tabs;
  final K tab;

  /// Null while the count is not known; the tab then has no number.
  final int? Function(K tab) countOf;
  final ValueChanged<K> onTab;
  final AsyncValue<StaffFeed<T>> feed;

  /// Throws when the read fails.
  final Future<Object?> Function() onRefresh;
  final VoidCallback onMore;
  final String emptyTitle;
  final String dashboardBody;
  final Widget Function(BuildContext context, T item) row;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final last = feed.value;
    void refresh() => unawaited(staffRefresh(context, onRefresh));
    return StaffScaffold(
      code: code,
      title: title,
      error: feed.error ?? last?.error,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s2,
              AppSpace.s4,
              AppSpace.s2,
            ),
            child: SegmentedTabs<K>(
              value: tab,
              onChanged: onTab,
              options: [
                for (final MapEntry(key: value, value: name) in tabs.entries)
                  SegmentOption(
                    value: value,
                    label: switch (countOf(value)) {
                      final count? => l.s23_tab(name, count),
                      null => name,
                    },
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncView<StaffFeed<T>>(
              // Another tab is another list: no loader left from the last one.
              key: ValueKey(tab),
              // A refresh changes the rows in place; failures have the banner
              // or the SnackBar of the pull.
              value: last == null ? feed : AsyncData(last),
              skeleton: (_) => const _QueueSkeleton(),
              error: (_, error, _) =>
                  StaffLoadError(error: error, onRetry: refresh),
              data: (context, feed) => RefreshIndicator(
                onRefresh: () => staffRefresh(context, onRefresh),
                child: _rows(context, feed),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rows(BuildContext context, StaffFeed<T> feed) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final partial = feed.error != null;
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          sliver: SliverList.separated(
            itemCount: feed.items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) => row(context, feed.items[i]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s2,
            AppSpace.s4,
            AppSpace.s6,
          ),
          sliver: SliverList.list(
            children: [
              // Half a queue is not an empty one.
              if (feed.items.isEmpty && !feed.hasMore)
                EmptyState(title: emptyTitle),
              if (partial)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    l.s23_partial,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              if (feed.hasMore)
                AppButton.outline(
                  partial ? l.retry : l.s23_more,
                  key: const Key('staff-more'),
                  size: AppButtonSize.small,
                  loading: feed.loadingMore,
                  onPressed: onMore,
                ),
              const SizedBox(height: AppSpace.s4),
              DashboardOnlyCard(body: dashboardBody),
            ],
          ),
        ),
      ],
    );
  }
}

class _QueueSkeleton extends StatelessWidget {
  const _QueueSkeleton();

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: AppSkeletonScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        children: [
          for (var i = 0; i < 4; i++)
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
                        AppSkeleton.line(widthFactor: 0.6),
                        const SizedBox(height: AppSpace.s2),
                        AppSkeleton.line(widthFactor: 0.8),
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
