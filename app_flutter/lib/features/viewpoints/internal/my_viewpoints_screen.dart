// lib/features/viewpoints/internal/my_viewpoints_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/review_queue.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/queue/sync_engine.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/viewpoints/internal/internal_entry.dart';
import 'package:photobooking/features/viewpoints/internal/my_viewpoints_controller.dart';

enum _Tab { mine, review }

/// S29.10 "Chỗ đứng của tôi": everything the collector captured, at every
/// spot, newest first (queue rows of this device first), with the admin's
/// "Chờ duyệt" tab. Staff only; the router guards it (a user who lost the
/// role still opens it to see what is left on the device, D18).
class MyViewpointsScreen extends ConsumerStatefulWidget {
  const MyViewpointsScreen({super.key, this.reviewTab = false});

  /// `?tab=review`: open on the "Chờ duyệt" tab.
  final bool reviewTab;

  @override
  ConsumerState<MyViewpointsScreen> createState() => _MyViewpointsScreenState();
}

class _MyViewpointsScreenState extends ConsumerState<MyViewpointsScreen>
    with WidgetsBindingObserver {
  final _scroll = ScrollController();
  late var _tab = widget.reviewTab ? _Tab.review : _Tab.mine;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.extentAfter < 240) {
      unawaited(ref.read(myViewpointsProvider.notifier).loadMore());
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(reviewQueueProvider);
    await ref.read(myViewpointsProvider.notifier).refresh();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/internal/viewpoints');
    }
  }

  Future<void> _delete(MyViewpointRow row, QueueItem? item) async {
    final l = context.l10n;
    final ok = await showConfirmSheet(
      context,
      title: item?.viewpointId == null
          ? l.s2910_deleteConfirm
          : l.s2910_deleteConfirmServer,
      confirmLabel: l.s2910_delete,
      keepLabel: l.s2910_keep,
    );
    if (!ok || item == null) return;
    // Before the draft exists, a photo that already reached the server is
    // dropped there too (a failed call only leaves a file the server removes
    // by itself). Once the draft exists, its photos are attached to it: the
    // server row keeps them.
    if (item.viewpointId == null) {
      final api = ref.read(staffViewpointsRepositoryProvider);
      for (final p in item.photos) {
        final id = p.fileId;
        if (id == null) continue;
        try {
          await api.deleteFile(id);
        } on Object {
          // Best effort.
        }
      }
    }
    await ref.read(viewpointQueueStoreProvider).remove(item.clientId);
  }

  void _openReview(ReviewQueue q) {
    if (q.reviewable.isEmpty) {
      setState(() => _tab = _Tab.review);
      return;
    }
    unawaited(
      context.push('/internal/viewpoints/${q.reviewable.first.id}/review'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final enabled = ref.watch(viewpointsEnabledProvider);
    final uid = ref.watch(authStateProvider).value?.uid;
    final access = ref.watch(staffAccessProvider).value;
    final isAdmin = access?.isAdmin ?? false;
    final items = enabled && uid != null
        ? ref.watch(queueItemsProvider(uid)).value ?? const <QueueItem>[]
        : const <QueueItem>[];
    final reviewValue = isAdmin ? ref.watch(reviewQueueProvider) : null;
    final review = reviewValue?.value;
    final status = syncStatusOf(items, running: false);
    return ScreenCode(
      ScreenCodes.myViewpoints,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s2,
                  vertical: AppSpace.s1,
                ),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key('my-vp-back'),
                      tooltip: l.s2909_back,
                      onPressed: _back,
                      icon: const AppIcon(AppIcons.back),
                    ),
                    Expanded(
                      child: Text(
                        l.s2910_title,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpace.s3,
                          vertical: AppSpace.s1,
                        ),
                        child: Text(
                          l.s2907_internal,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onPrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpace.s2),
                  ],
                ),
              ),
              if (isAdmin)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s4,
                    vertical: AppSpace.s1,
                  ),
                  child: SegmentedTabs<_Tab>(
                    options: [
                      SegmentOption(value: _Tab.mine, label: l.s2910_mine),
                      SegmentOption(
                        value: _Tab.review,
                        label: review == null
                            ? l.s2910_pendingTab
                            : l.s2910_pending(review.reviewable.length),
                      ),
                    ],
                    value: _tab,
                    onChanged: (t) {
                      if (t == _Tab.mine) {
                        setState(() => _tab = t);
                      } else if (review != null) {
                        _openReview(review);
                      } else {
                        setState(() => _tab = t);
                      }
                    },
                  ),
                ),
              if (_tab == _Tab.mine &&
                  (status.pending > 0 || status.pause != null))
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s4,
                    vertical: AppSpace.s1,
                  ),
                  child: _QueueBanner(
                    status: status,
                    onRetry: () => ref.read(viewpointSyncEngineProvider).poke(),
                    onSignIn: () => unawaited(handleMfaRequired(context, ref)),
                  ),
                ),
              Expanded(
                child: _tab == _Tab.review
                    ? _ReviewList(
                        value: reviewValue,
                        onRetry: () => ref.invalidate(reviewQueueProvider),
                        onRefresh: _refresh,
                      )
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: _MineList(
                          scroll: _scroll,
                          uid: uid ?? '',
                          items: items,
                          isAdmin: isAdmin,
                          onDelete: _delete,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueBanner extends StatelessWidget {
  const _QueueBanner({
    required this.status,
    required this.onRetry,
    required this.onSignIn,
  });

  final SyncStatus status;
  final VoidCallback onRetry;
  final VoidCallback onSignIn;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final pause = status.pause;
    final (title, sub, action, onTap) = switch (pause) {
      QueuePause.forbidden => (l.s2910_forbidden, null, null, null),
      QueuePause.mfa => (l.s2910_pausedMfa, null, null, onSignIn),
      QueuePause.auth => (l.s2910_pausedAuth, null, null, onSignIn),
      null => (
        l.s2910_queueTitle(status.pending),
        l.s2910_queueSub,
        l.s2910_retry,
        onRetry,
      ),
    };
    final tappable = pause != null && onTap != null;
    return Semantics(
      container: true,
      button: tappable,
      child: GestureDetector(
        key: const Key('my-vp-banner'),
        behavior: HitTestBehavior.opaque,
        onTap: tappable ? onTap : null,
        child: GlassCard(
          highlight: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s3,
              vertical: AppSpace.s2,
            ),
            child: Row(
              children: [
                const AppIcon(AppIcons.cloudOff, color: AppColors.warning),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (sub != null)
                        Text(sub, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                if (action != null)
                  InkWell(
                    key: const Key('my-vp-retry'),
                    onTap: onTap,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.s2),
                      child: Text(
                        action,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MineList extends ConsumerWidget {
  const _MineList({
    required this.scroll,
    required this.uid,
    required this.items,
    required this.isAdmin,
    required this.onDelete,
  });

  final ScrollController scroll;
  final String uid;
  final List<QueueItem> items;
  final bool isAdmin;
  final Future<void> Function(MyViewpointRow, QueueItem?) onDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final server = ref.watch(myViewpointsProvider);
    final now = ref.watch(clockProvider)();
    List<MyViewpointRow> rows(List<StaffViewpoint> v, Map<String, String> n) =>
        mergeRows(
          items,
          v,
          uid: uid,
          isAdmin: isAdmin,
          nowUtc: now,
          l: l,
          spotNames: n,
        );
    // Rows of the device never wait for the server.
    final names = <String, String>{};
    for (final id in {for (final v in server.value ?? const []) v.spotId}) {
      final name = ref.watch(spotProvider(id)).value?.name;
      if (name != null) names[id] = name;
    }
    final hasMore = ref.watch(myViewpointsProvider.notifier).hasMore;
    return AsyncView<List<StaffViewpoint>>(
      value: server,
      onRetry: () => ref.invalidate(myViewpointsProvider),
      error: (context, _, _) => _RowList(
        scroll: scroll,
        rows: rows(const [], names),
        items: items,
        onDelete: onDelete,
        footer: Center(
          child: AppButton.outline(
            l.retry,
            onPressed: () => ref.invalidate(myViewpointsProvider),
          ),
        ),
      ),
      data: (context, v) => _RowList(
        scroll: scroll,
        rows: rows(v, names),
        items: items,
        onDelete: onDelete,
        footer: hasMore ? const Center(child: DotRingLoader()) : null,
      ),
    );
  }
}

class _RowList extends StatelessWidget {
  const _RowList({
    required this.scroll,
    required this.rows,
    required this.items,
    required this.onDelete,
    this.footer,
  });

  final ScrollController scroll;
  final List<MyViewpointRow> rows;
  final List<QueueItem> items;
  final Future<void> Function(MyViewpointRow, QueueItem?) onDelete;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      key: const Key('my-vp-list'),
      controller: scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s2,
      ),
      itemCount: rows.length + (footer == null ? 0 : 1),
      itemBuilder: (context, i) {
        if (i == rows.length) {
          return Padding(
            padding: const EdgeInsets.all(AppSpace.s4),
            child: footer,
          );
        }
        final row = rows[i];
        final item = row.kind == MyRowKind.queued
            ? items.where((q) => q.clientId == row.clientId).firstOrNull
            : null;
        return _VpRow(
          row: row,
          onDelete: item == null ? null : () => onDelete(row, item),
        );
      },
    );
  }
}

class _VpRow extends StatelessWidget {
  const _VpRow({required this.row, this.onDelete});

  final MyViewpointRow row;
  final Future<void> Function()? onDelete;

  Color _tone(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final l = context.l10n;
    if (row.needsFix || row.label == l.s2910_statusRejected) {
      return AppColors.error;
    }
    if (row.label == l.s2910_statusApproved) {
      return dark ? AppColorsDark.success : AppColors.success;
    }
    if (row.label == l.s2910_statusQueued ||
        row.label == l.s2910_statusSubmitted) {
      return AppColors.warning;
    }
    return Theme.of(context).colorScheme.onSurfaceVariant;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final tone = _tone(context);
    final path = row.editPath;
    final action = row.needsFix
        ? l.s2910_fix
        : row.rejectReason != null && path != null
        ? l.s2910_fixResubmit
        : null;
    final reason = row.rejectReason;
    final meta = row.needsFix
        ? row.errorText!
        : reason != null
        ? '“$reason”'
        : row.sub;
    final metaColor = row.needsFix || reason != null
        ? AppColors.error
        : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      key: Key('my-vp-row-${row.key}'),
      onTap: path == null ? null : () => unawaited(context.push(path)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: SizedBox(
                width: AppSpace.s12,
                height: AppSpace.s12,
                child: row.thumbUrl == null
                    ? ColoredBox(
                        color: theme.colorScheme.surfaceContainerHighest,
                        child: const AppIcon(AppIcons.image),
                      )
                    : NetworkPhoto(url: row.thumbUrl!),
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    meta,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: metaColor,
                    ),
                  ),
                  if (reason != null || row.needsFix)
                    Text(
                      row.sub,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  if (action != null)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s1),
                      child: Text(
                        action,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            DecoratedBox(
              decoration: BoxDecoration(
                color: tone.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s2,
                  vertical: AppSpace.s1,
                ),
                child: Text(
                  row.label,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: tone,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            if (onDelete != null)
              PopupMenuButton<void>(
                key: Key('my-vp-menu-${row.key}'),
                tooltip: l.s2910_menu,
                icon: const AppIcon(AppIcons.more),
                itemBuilder: (_) => [
                  PopupMenuItem<void>(
                    key: Key('my-vp-delete-${row.key}'),
                    onTap: () => unawaited(onDelete!()),
                    child: Text(l.s2910_delete),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The admin's waiting rows (`?tab=review`), oldest first; a tap opens S29.11.
class _ReviewList extends StatelessWidget {
  const _ReviewList({
    required this.value,
    required this.onRetry,
    required this.onRefresh,
  });

  final AsyncValue<ReviewQueue>? value;
  final VoidCallback onRetry;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final v = value;
    if (v == null) return const SizedBox.shrink();
    return AsyncView<ReviewQueue>(
      value: v,
      onRetry: onRetry,
      data: (context, q) {
        final all = [...q.reviewable, ...q.ownBlocked];
        if (all.isEmpty) {
          return Center(
            key: const Key('my-vp-review-empty'),
            child: Text(l.s2910_reviewEmpty),
          );
        }
        return RefreshIndicator(
          onRefresh: onRefresh,
          child: ListView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s4,
              vertical: AppSpace.s2,
            ),
            children: [
              for (final r in all)
                ListTile(
                  key: Key('my-vp-review-${r.id}'),
                  contentPadding: EdgeInsets.zero,
                  title: Text(r.name),
                  subtitle: r.reviewableByMe
                      ? null
                      : Text(
                          l.s2910_ownBlocked,
                          style: theme.textTheme.bodySmall,
                        ),
                  enabled: r.reviewableByMe,
                  onTap: r.reviewableByMe
                      ? () => unawaited(
                          context.push('/internal/viewpoints/${r.id}/review'),
                        )
                      : null,
                ),
            ],
          ),
        );
      },
    );
  }
}
