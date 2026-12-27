// lib/features/spot_walks/my_spot_walks_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/features/spot_walks/my_spot_walks_controller.dart';
import 'package:photobooking/features/spot_walks/reward_card.dart';
import 'package:photobooking/features/spot_walks/walk_copy.dart';
import 'package:photobooking/features/spot_walks/walk_delete_sheet.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_sheet.dart';
import 'package:photobooking/features/spots/spot_format.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// S29.16 "Đóng góp của tôi": the walks on this phone and the ones sent, with
/// where each stands, and the fee rewards they earned. Works while recording
/// is off, so nothing is stuck on the phone. Walks are made by using the maps,
/// so there is no button to record one.
class MySpotWalksScreen extends ConsumerWidget {
  const MySpotWalksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    return ScreenCode(
      ScreenCodes.mySpotWalks,
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon: const AppIcon(AppIcons.back),
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/profile'),
          ),
          title: Text(context.l10n.s2916_title),
        ),
        body: SafeArea(
          child: uid == null
              ? const SizedBox.shrink()
              : _WalkList(key: ValueKey(uid), uid: uid),
        ),
      ),
    );
  }
}

class _WalkList extends ConsumerStatefulWidget {
  const _WalkList({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<_WalkList> createState() => _WalkListState();
}

class _WalkListState extends ConsumerState<_WalkList> {
  /// How close to the end the next page is asked for.
  static const _loadMoreWithin = 240.0;

  final _scroll = ScrollController();

  MySpotWalksController get _controller =>
      ref.read(mySpotWalksControllerProvider(widget.uid).notifier);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_checkEnd);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _checkEnd() {
    if (!mounted || !_scroll.hasClients) return;
    if (_scroll.position.extentAfter >= _loadMoreWithin) return;
    if (ref.read(mySpotWalksControllerProvider(widget.uid)).wantsMore) {
      unawaited(_controller.loadMore());
    }
  }

  void _refresh() => unawaited(_controller.refresh());

  Future<void> _delete(WalkRow row) async {
    final controller = _controller;
    switch (row) {
      case LocalWalkRow(:final item):
        await confirmDeleteWalk(context, ref, local: item);
      case SentWalkRow(:final walk):
        final gone = await confirmDeleteWalk(
          context,
          ref,
          remote: walk,
          onPublished: () {
            if (mounted) _refresh();
          },
        );
        if (gone && mounted) controller.removed(walk.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = widget.uid;
    final state = ref.watch(mySpotWalksControllerProvider(uid));
    final local = ref.watch(localWalksProvider(uid));
    final rewards = ref.watch(myFeeRewardsProvider(uid)).value;
    final now = ref.watch(clockProvider)();
    final rows = mergeWalkRows(local.value ?? const [], state.sent);
    // A short page may not fill the screen, so no scroll would ask for more.
    if (state.wantsMore) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkEnd());
    }

    final localKnown = local.hasValue || local.hasError;
    final empty =
        rows.isEmpty &&
        localKnown &&
        !state.loading &&
        !state.failed &&
        state.next == null;
    final Widget? footer;
    if (state.failed) {
      footer = _RetryLine(
        key: const Key('my-walks-retry'),
        label: l.s2916_sentError,
        onTap: _refresh,
      );
    } else if (state.loading || (rows.isEmpty && !localKnown)) {
      footer = const _RowsSkeleton(key: Key('my-walks-skeleton'));
    } else if (state.moreFailed) {
      footer = _RetryLine(
        key: const Key('my-walks-more-retry'),
        label: l.s2916_moreError,
        onTap: () => unawaited(_controller.loadMore()),
      );
    } else if (state.loadingMore) {
      footer = const Padding(
        padding: EdgeInsets.all(AppSpace.s4),
        child: Center(child: DotRingLoader(size: LoaderSize.inline)),
      );
    } else {
      footer = null;
    }

    return RefreshIndicator(
      onRefresh: () => _controller.refresh(),
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s2,
              AppSpace.s4,
              0,
            ),
            sliver: SliverToBoxAdapter(child: RewardCard(rewards: rewards)),
          ),
          if (empty)
            SliverToBoxAdapter(child: _Empty(uid: uid))
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
              sliver: SliverList.separated(
                itemCount: rows.length,
                separatorBuilder: (_, _) => const Divider(height: 1),
                itemBuilder: (_, i) => _WalkRowTile(
                  key: Key('walk-row-${rows[i].key}'),
                  row: rows[i],
                  now: now,
                  onDelete: _delete,
                ),
              ),
            ),
          if (footer != null)
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
              sliver: SliverToBoxAdapter(child: footer),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s6)),
        ],
      ),
    );
  }
}

/// S29.16-empty. The switch is offered only where S22.03 shows it.
class _Empty extends ConsumerWidget {
  const _Empty({required this.uid});

  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final offerSwitch =
        ref.watch(spotWalksEnabledProvider) &&
        ref.watch(walkConsentProvider(uid)) != WalkConsent.granted;
    return EmptyState(
      key: const Key('my-walks-empty'),
      illustration: CircleAvatar(
        radius: 48,
        backgroundColor: scheme.surfaceContainerHighest,
        child: AppIcon(
          AppIcons.directionsWalk,
          size: 40,
          color: scheme.onSurfaceVariant,
        ),
      ),
      title: l.s2916_emptyTitle,
      body: l.s2916_emptyBody,
      actionLabel: offerSwitch ? l.s2916_enable : null,
      onAction: () => unawaited(context.push('/settings/privacy')),
    );
  }
}

enum _Tone { neutral, waiting, good, bad }

/// What a row shows and does.
class _RowView {
  const _RowView({
    required this.title,
    required this.status,
    required this.tone,
    required this.meta,
    this.note,
    this.noteIsError = false,
    this.path,
    this.actions = const [],
    required this.canDelete,
  });

  factory _RowView.of(AppLocalizations l, WalkRow row, DateTime now) =>
      switch (row) {
        LocalWalkRow(:final item) => _RowView._local(l, item, now),
        SentWalkRow(:final walk) => _RowView._sent(l, walk),
      };

  factory _RowView._local(AppLocalizations l, WalkItem item, DateTime now) {
    final (status, tone) = switch (item.state) {
      // `localWalksProvider` leaves the unresolved ones out.
      WalkItemState.unresolved ||
      WalkItemState.candidate => (l.s2916_stCandidate, _Tone.neutral),
      WalkItemState.queued => (l.s2916_stQueued, _Tone.waiting),
      WalkItemState.needsFix => (l.s2916_stNeedsFix, _Tone.bad),
      WalkItemState.pausedAuth => (l.s2916_stPausedAuth, _Tone.waiting),
    };
    final error = item.state == WalkItemState.needsFix ? item.lastError : null;
    return _RowView(
      title: _title(item.name) ?? _title(item.targetSpotName),
      status: status,
      tone: tone,
      meta: l.s2916_meta(_kind(l, item.kind), walkLength(item.lengthM)),
      note: item.state == WalkItemState.candidate
          ? l.s2916_expires(walkDaysLeft(item, now))
          : error == null
          ? null
          : walkErrorText(l, error),
      noteIsError: error != null,
      path: item.state.isEditable ? walkReviewLink(item.clientId) : null,
      canDelete: true,
    );
  }

  factory _RowView._sent(AppLocalizations l, SpotWalk walk) {
    final (status, tone) = switch (walk.status) {
      SpotWalkStatus.processing => (l.s2916_stProcessing, _Tone.waiting),
      SpotWalkStatus.needsReview => (l.s2916_stNeedsReview, _Tone.waiting),
      SpotWalkStatus.published => (l.s2916_stPublished, _Tone.good),
      SpotWalkStatus.rejected => (l.s2916_stRejected, _Tone.bad),
      SpotWalkStatus.removed => (l.s2916_stRemoved, _Tone.neutral),
    };
    final rejected = walk.status == SpotWalkStatus.rejected;
    final removed = walk.status == SpotWalkStatus.removed;
    final note = [
      if (rejected || removed)
        if (walk.reason case final reason?) walkReasonText(l, reason),
      if (removed && walk.reward == FeeRewardStatus.revoked)
        l.s2916_rewardRevoked,
    ].join(' ');
    return _RowView(
      title: _title(walk.name),
      status: status,
      tone: tone,
      meta: l.s2916_meta(
        _kind(l, walk.kind),
        formatDayMonth(toVn(walk.createdAt)),
      ),
      note: note.isEmpty ? null : note,
      noteIsError: rejected,
      path: switch (walk.spotId) {
        final id? when walk.status == SpotWalkStatus.published => _spot(id),
        _ => null,
      },
      actions: [
        if (walk.reason == SpotWalkReason.alreadyExists)
          if (walk.existingSpotId case final id?)
            (key: 'spot', label: l.s2916_openSpot, path: _spot(id)),
        if (rejected)
          if (walk.targetSpotId case final id?)
            (key: 'map', label: l.s2916_openMap, path: viewpointMapLink(id)),
      ],
      canDelete: walk.status != SpotWalkStatus.published && !removed,
    );
  }

  static String _spot(String id) => '/spots/${Uri.encodeComponent(id)}';

  static String? _title(String? name) =>
      name == null || name.trim().isEmpty ? null : name;

  static String _kind(AppLocalizations l, SpotWalkKind kind) => switch (kind) {
    SpotWalkKind.newSpot => l.s2916_kindNew,
    SpotWalkKind.fillGap => l.s2916_kindFill,
    SpotWalkKind.refineBorder => l.s2916_kindBorder,
  };

  /// Null for a new spot without a name yet.
  final String? title;
  final String status;
  final _Tone tone;
  final String meta;
  final String? note;
  final bool noteIsError;

  /// What a tap on the row opens.
  final String? path;
  final List<({String key, String label, String path})> actions;

  /// Not once it was on the map: the server refuses it.
  final bool canDelete;
}

class _WalkRowTile extends StatelessWidget {
  const _WalkRowTile({
    super.key,
    required this.row,
    required this.now,
    required this.onDelete,
  });

  final WalkRow row;
  final DateTime now;
  final Future<void> Function(WalkRow row) onDelete;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final v = _RowView.of(l, row, now);
    final path = v.path;
    void open(String to) => unawaited(context.push(to));
    void delete() => unawaited(onDelete(row));
    return InkWell(
      onTap: path == null ? null : () => open(path),
      onLongPress: v.canDelete ? delete : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: SizedBox.square(
                dimension: AppSpace.s12,
                child: Center(
                  child: AppIcon(
                    AppIcons.directionsWalk,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.title ?? l.s2916_unnamed,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpace.s1),
                  Wrap(
                    spacing: AppSpace.s2,
                    runSpacing: AppSpace.s1,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _StatusPill(label: v.status, tone: v.tone),
                      Text(
                        v.meta,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if (v.note case final note?)
                    Padding(
                      padding: const EdgeInsets.only(top: AppSpace.s1),
                      child: Text(
                        note,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: v.noteIsError
                              ? scheme.error
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (v.actions.isNotEmpty)
                    Wrap(
                      spacing: AppSpace.s2,
                      children: [
                        for (final a in v.actions)
                          AppButton.outline(
                            a.label,
                            key: Key('walk-${a.key}-${row.key}'),
                            size: AppButtonSize.xsmall,
                            onPressed: () => open(a.path),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            if (v.canDelete)
              PopupMenuButton<void>(
                key: Key('walk-menu-${row.key}'),
                tooltip: l.s2916_menu,
                icon: const AppIcon(AppIcons.more),
                itemBuilder: (_) => [
                  PopupMenuItem<void>(
                    key: Key('walk-delete-${row.key}'),
                    onTap: delete,
                    child: Text(l.s2915_deleteGo),
                  ),
                ],
              )
            else if (path != null)
              const Padding(
                padding: EdgeInsets.all(AppSpace.s3),
                child: AppIcon(AppIcons.chevron),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.tone});

  final String label;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final (background, ink) = switch (tone) {
      _Tone.neutral => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
      // Yellow text is unreadable on a light theme.
      _Tone.waiting => (
        AppColors.warning.withValues(alpha: 0.2),
        scheme.onSurface,
      ),
      _Tone.good =>
        dark
            ? (AppColorsDark.successSubtle, AppColorsDark.success)
            : (AppColors.successSubtle, AppColors.success),
      _Tone.bad => (scheme.error.withValues(alpha: 0.16), scheme.error),
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s2,
          vertical: AppSpace.s1,
        ),
        child: Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: ink,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _RetryLine extends StatelessWidget {
  const _RetryLine({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) =>
      Center(child: AppButton.text(label, onPressed: onTap));
}

class _RowsSkeleton extends StatelessWidget {
  const _RowsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: Column(
      children: [
        for (var i = 0; i < 4; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
            child: Row(
              children: [
                AppSkeleton.box(
                  width: AppSpace.s12,
                  height: AppSpace.s12,
                  radius: AppRadius.md,
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(child: AppSkeleton.line(height: 16)),
              ],
            ),
          ),
      ],
    ),
  );
}
