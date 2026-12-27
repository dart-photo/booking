// lib/features/staff/staff_home_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/data/staff/staff_queue.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// How often S23.09 reads the queues again while it is on screen.
const staffHomeRefreshEvery = Duration(seconds: 60);

/// S23.09 "Việc nội bộ": the queues of the user's role, overdue ones first.
/// Lives inside `StaffGate`, which removes it when the access is not open.
class StaffHomeScreen extends ConsumerWidget {
  const StaffHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    final access = backOfficeAccessFor(
      ref.watch(backOfficeAccessProvider),
      uid,
    );
    return uid != null && access is BackOfficeOpen
        ? _StaffHome(key: ValueKey(uid), uid: uid, access: access)
        : const SizedBox.shrink();
  }
}

class _StaffHome extends ConsumerStatefulWidget {
  const _StaffHome({super.key, required this.uid, required this.access});

  final String uid;
  final BackOfficeOpen access;

  @override
  ConsumerState<_StaffHome> createState() => _StaffHomeState();
}

class _StaffHomeState extends ConsumerState<_StaffHome> {
  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _foreground = true;

  /// False while another page covers this one.
  bool _uncovered = false;
  Future<void>? _loading;

  late final _overview = staffOverviewProvider(widget.uid);

  bool get _active => _foreground && _uncovered;

  @override
  void initState() {
    super.initState();
    _foreground = switch (WidgetsBinding.instance.lifecycleState) {
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => false,
      _ => true,
    };
    _lifecycle = AppLifecycleListener(
      onHide: () => _update(() => _foreground = false),
      onShow: () => _update(() => _foreground = true),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The navigator turns tickers off under an opaque page.
    final uncovered = TickerMode.valuesOf(context).enabled;
    if (uncovered != _uncovered) _update(() => _uncovered = uncovered);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _update(VoidCallback change) {
    final was = _active;
    change();
    if (_active == was) return;
    _timer?.cancel();
    if (!_active) return;
    // Loading changes providers, which a build may not do.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _active) _resume();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Back on screen: reads at once when the numbers are a minute old, else
  /// when they will be.
  void _resume() {
    final readAt = ref.read(_overview).value?.readAt;
    final left = readAt == null
        ? Duration.zero
        : staffHomeRefreshEvery - ref.read(clockProvider)().difference(readAt);
    if (left <= Duration.zero) {
      unawaited(_load());
    } else {
      // The phone's clock may have been set back.
      _arm(left < staffHomeRefreshEvery ? left : staffHomeRefreshEvery);
    }
  }

  void _arm(Duration after) {
    _timer?.cancel();
    if (_active) _timer = Timer(after, () => unawaited(_load()));
  }

  /// One request at a time; the next one is a minute after it ends.
  Future<void> _load() => _loading ??= _read().whenComplete(() {
    _loading = null;
    if (mounted) _arm(staffHomeRefreshEvery);
  });

  Future<void> _read() async {
    _timer?.cancel();
    // The first build has already started one.
    if (!ref.read(_overview).isLoading) ref.invalidate(_overview);
    try {
      await ref.read(_overview.future);
    } on Object {
      // Shown from the provider's state.
    }
  }

  Future<void> _pull() async {
    await _load();
    if (!mounted) return;
    final error = ref.read(_overview).error;
    // Offline has the banner; the refused ones leave this screen.
    if (error == null ||
        !const {
          StaffFailure.busy,
          StaffFailure.unknown,
        }.contains(staffFailureOf(error))) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(errorMessage(error, context.l10n))));
  }

  @override
  Widget build(BuildContext context) {
    final overview = ref.watch(_overview);
    final last = overview.value;
    return StaffScaffold(
      code: ScreenCodes.staffHome,
      title: context.l10n.s2309_title,
      error: overview.error,
      body: AsyncView<StaffOverview>(
        // Once there are numbers, a refresh every minute changes them in
        // place: no spinner and no SnackBar each time.
        value: last == null ? overview : AsyncData(last),
        onRetry: () => unawaited(_load()),
        skeleton: (_) => const _HomeSkeleton(),
        data: (context, overview) => RefreshIndicator(
          onRefresh: _pull,
          child: _HomeList(access: widget.access, overview: overview),
        ),
      ),
    );
  }
}

const _pagePadding = EdgeInsets.fromLTRB(
  AppSpace.s4,
  AppSpace.s2,
  AppSpace.s4,
  AppSpace.s6,
);

class _HomeList extends ConsumerWidget {
  const _HomeList({required this.access, required this.overview});

  final BackOfficeOpen access;
  final StaffOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final now = ref.watch(clockProvider)();
    final rows = staffQueueRows(overview.cards, access.role, now);
    final nothingWaits = rows.every((r) => r.open == 0 && !r.failed);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: _pagePadding,
      children: [
        _Me(access: access, now: now),
        const SizedBox(height: AppSpace.s4),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpace.s2,
          children: [
            Semantics(
              header: true,
              child: Text(l.s2309_section, style: theme.textTheme.titleMedium),
            ),
            Text(
              l.s2309_updated(formatHm(toVn(overview.readAt))),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s2),
        // The rows stay below: a queue without waiting work still opens.
        if (nothingWaits) EmptyState(title: l.s2309_empty),
        for (final (i, row) in rows.indexed) ...[
          if (i > 0) const Divider(height: 1),
          _QueueRow(key: Key('staff-queue-${row.queue.name}'), row, now: now),
        ],
        const SizedBox(height: AppSpace.s4),
        Text(
          l.s2309_foot,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

/// Who is signed in, and how long the back office stays open.
class _Me extends StatelessWidget {
  const _Me({required this.access, required this.now});

  final BackOfficeOpen access;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final role = switch (access.role) {
      BackOfficeRole.admin => l.s2309_roleAdmin,
      BackOfficeRole.finance => l.s2309_roleFinance,
      BackOfficeRole.support => l.s2309_roleSupport,
      BackOfficeRole.sales => l.s2309_roleSales,
    };
    final name = access.displayName ?? '';
    return Row(
      children: [
        AppAvatar(name: name, size: AppAvatarSize.sm, decorative: true),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (name.isNotEmpty)
                Text(name, style: theme.textTheme.titleSmall),
              Text(
                l.s2309_session(
                  role,
                  staffWaitText(l, access.expiresAt.difference(now)),
                ),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

(IconData, String) _lookOf(StaffQueue queue, AppLocalizations l) =>
    switch (queue) {
      StaffQueue.inbox => (AppIcons.supportAgent, l.s23_queueInbox),
      StaffQueue.reports => (AppIcons.flag, l.s23_queueReports),
      StaffQueue.disputes => (AppIcons.gavel, l.s23_queueDisputes),
      StaffQueue.awards => (AppIcons.trophy, l.s23_queueAwards),
      StaffQueue.payouts => (AppIcons.wallet, l.s23_queuePayouts),
      StaffQueue.refunds => (AppIcons.undo, l.s23_queueRefunds),
      StaffQueue.verifications => (
        AppIcons.verifiedUser,
        l.s23_queueVerifications,
      ),
    };

/// One queue (mock `.nrow`): what it is, the longest wait, how many are
/// overdue and how many wait.
class _QueueRow extends StatelessWidget {
  const _QueueRow(this.row, {super.key, required this.now});

  final StaffQueueCount row;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final (icon, name) = _lookOf(row.queue, l);
    final waited = row.oldestAt == null ? null : now.difference(row.oldestAt!);
    final sub = switch (waited) {
      _ when row.failed => l.s2309_failed,
      _ when row.open == 0 => l.s2309_none,
      null => null,
      // Overdue work is always told in hours.
      final w when row.late > 0 && w.inHours > 0 => l.s2309_oldest(
        l.s23_waitHours(w.inHours),
      ),
      final w => l.s2309_oldest(staffWaitText(l, w)),
    };
    final late = row.late > 0 ? l.s2309_late(row.late) : null;
    final badge = late == null ? null : OverdueBox(late);
    // Large text leaves no room for the badge at the side.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    void open() => context.push('$staffHomePath/${row.queue.name}');
    return Semantics(
      button: true,
      label: [
        name,
        if (!row.failed) l.s2309_openA11y(row.open),
        ?late,
        if (row.failed || row.open > 0) ?sub,
      ].join(', '),
      excludeSemantics: true,
      onTap: open,
      child: InkWell(
        onTap: open,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppSpace.s12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: theme.colorScheme.surfaceContainerHighest,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s2),
                    child: AppIcon(
                      icon,
                      size: AppIconSize.sm,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpace.s3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: theme.textTheme.titleSmall),
                      if (sub != null)
                        Text(sub, style: theme.textTheme.bodySmall),
                      if (stacked) ?badge,
                    ],
                  ),
                ),
                if (!stacked) ?badge,
                if (!row.failed) ...[
                  const SizedBox(width: AppSpace.s3),
                  Text(
                    '${row.open}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  static Widget _line(Widget lead) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
    child: Row(
      children: [
        lead,
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSkeleton.line(widthFactor: 0.4),
              const SizedBox(height: AppSpace.s2),
              AppSkeleton.line(widthFactor: 0.6),
            ],
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: AppSkeletonScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: _pagePadding,
        children: [
          _line(AppAvatar.skeleton(size: AppAvatarSize.sm)),
          for (var i = 0; i < 4; i++) _line(AppSkeleton.circle(size: 36)),
        ],
      ),
    ),
  );
}
