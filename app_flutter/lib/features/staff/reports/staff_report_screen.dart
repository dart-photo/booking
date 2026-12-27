// lib/features/staff/reports/staff_report_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/data/staff/staff_report.dart';
import 'package:photobooking/data/staff/staff_report_repository.dart';
import 'package:photobooking/features/staff/reports/report_action_sheet.dart';
import 'package:photobooking/features/staff/reports/report_labels.dart';
import 'package:photobooking/features/staff/reports/staff_reports_screen.dart';
import 'package:photobooking/features/staff/widgets/dashboard_only_card.dart';
import 'package:photobooking/features/staff/widgets/ephemeral_image.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

/// S23.05-detail: what was reported, whose it is, who reported it, and the
/// decision.
class StaffReportScreen extends ConsumerWidget {
  const StaffReportScreen({super.key, required this.targetKey});

  final String targetKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    return uid == null
        ? const SizedBox.shrink()
        : _StaffReport(
            key: ValueKey((uid, targetKey)),
            uid: uid,
            targetKey: targetKey,
          );
  }
}

class _StaffReport extends ConsumerStatefulWidget {
  const _StaffReport({super.key, required this.uid, required this.targetKey});

  final String uid;
  final String targetKey;

  @override
  ConsumerState<_StaffReport> createState() => _StaffReportState();
}

class _StaffReportState extends ConsumerState<_StaffReport> {
  late final _report = staffReportProvider((
    uid: widget.uid,
    targetKey: widget.targetKey,
  ));

  /// The last action or context load that did not reach the server.
  Object? _offline;

  /// A decision was made and the next report is being looked up.
  bool _leaving = false;

  /// Kept here, not in a provider: the server logs every look, so it is read
  /// on a tap only and never again by a refresh or a rebuild.
  List<ReportContextMessage>? _context;
  bool _contextLoading = false;

  Future<void> _refresh() async {
    setState(() => _offline = null);
    ref.invalidate(_report);
    try {
      await ref.read(_report.future);
    } on Object {
      // Shown from the provider's state.
    }
  }

  Future<void> _loadContext() async {
    if (_contextLoading || _context != null) return;
    setState(() => _contextLoading = true);
    try {
      final messages = await ref
          .read(staffReportRepositoryProvider)
          .context(widget.targetKey);
      if (mounted) setState(() => _context = messages);
    } on Object catch (e) {
      if (!mounted) return;
      final failure = await handleStaffFailure(ref, e);
      if (!mounted) return;
      final l = context.l10n;
      if (failure == StaffFailure.offline) {
        setState(() => _offline = e);
      } else {
        _toast(switch (failure) {
          StaffFailure.handledElsewhere => l.s23_handledElsewhere,
          StaffFailure.forbidden => l.s23_forbidden,
          StaffFailure.busy => l.s23_busy,
          _ => errorMessage(e, l),
        });
      }
    } finally {
      if (mounted) setState(() => _contextLoading = false);
    }
  }

  void _toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _decide(
    StaffReportDetail detail, {
    required bool dismiss,
  }) async {
    final result = await showReportActionSheet(
      context,
      detail: detail,
      dismiss: dismiss,
      onOffline: (error) {
        if (mounted) setState(() => _offline = error);
      },
    );
    if (result == null || !mounted) return;
    final l = context.l10n;
    final done = result.done;
    _toast(
      done == null
          ? l.s23_handledElsewhere
          : reportDoneText(done, detail.group.type, l),
    );
    final openList = staffReportsProvider((
      uid: widget.uid,
      tab: StaffReportTab.open,
    ));
    final before = ref.read(openList.exists)
        ? ref.read(openList).value?.items ?? const <StaffReportRow>[]
        : const <StaffReportRow>[];
    ref
      ..invalidate(staffReportsProvider)
      ..invalidate(staffOverviewProvider);
    if (done == null) return _toList();

    setState(() => _leaving = true);
    StaffReportRow? next;
    try {
      final fresh = await ref
          .read(staffReportRepositoryProvider)
          .list(StaffReportTab.open);
      next = nextOpenReport(
        handled: widget.targetKey,
        before: before,
        fresh: fresh.items,
      );
    } on Object {
      // The list says what is wrong.
    }
    if (!mounted) return;
    if (next == null) return _toList();
    context.pushReplacement(staffReportPath(next.targetKey));
  }

  void _toList() =>
      context.canPop() ? context.pop() : context.go(staffReportsPath);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final report = ref.watch(_report);
    final failure = switch (report.error) {
      final error? => staffFailureOf(error),
      null => null,
    };
    final gone = failure == StaffFailure.handledElsewhere;
    final detail = gone ? null : report.value;
    return StaffScaffold(
      code: ScreenCodes.staffReports,
      codeLabel: 'detail',
      title: detail == null
          ? l.s23_queueReports
          : l.s2305_detailTitle(reportTypeLook(detail.group.type, l).$2),
      error: report.error ?? _offline,
      footer: detail == null
          ? null
          : _footer(
              detail,
              offline: failure == StaffFailure.offline || _offline != null,
            ),
      body: gone
          ? EmptyState(
              title: l.s23_handledElsewhere,
              actionLabel: l.s23_backToList,
              onAction: _toList,
            )
          : AsyncView<StaffReportDetail>(
              value: quietOffline(report),
              onRetry: () => unawaited(_refresh()),
              skeleton: (_) => const _DetailSkeleton(),
              data: (context, detail) => RefreshIndicator(
                onRefresh: _refresh,
                child: _Detail(
                  detail: detail,
                  messages: _context,
                  loadingContext: _contextLoading,
                  onContext: () => unawaited(_loadContext()),
                ),
              ),
            ),
    );
  }

  Widget? _footer(StaffReportDetail detail, {required bool offline}) {
    final l = context.l10n;
    final actions = reportActionsOf(detail);
    if (detail.group.tab != StaffReportTab.open || actions.isEmpty) return null;
    // Nothing can be decided until the server answers again.
    if (offline) {
      return AppFooterBar(
        child: AppButton.outline(
          l.retry,
          key: const Key('report-retry'),
          onPressed: () => unawaited(_refresh()),
        ),
      );
    }
    final dismiss = AppButton.outline(
      l.s2305_dismiss,
      key: const Key('report-dismiss'),
      onPressed: _leaving
          ? null
          : () => unawaited(_decide(detail, dismiss: true)),
    );
    if (actions.length == 1) return AppFooterBar(child: dismiss);
    final act = AppButton.primary(
      l.s2305_act,
      key: const Key('report-act'),
      loading: _leaving,
      onPressed: () => unawaited(_decide(detail, dismiss: false)),
    );
    return AppFooterBar(
      // Large text needs the whole width for each.
      child: MediaQuery.textScalerOf(context).scale(1) > 1.3
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                act,
                const SizedBox(height: AppSpace.s2),
                dismiss,
              ],
            )
          : Row(
              children: [
                Expanded(child: dismiss),
                const SizedBox(width: AppSpace.s2),
                Expanded(child: act),
              ],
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

class _Detail extends StatelessWidget {
  const _Detail({
    required this.detail,
    required this.messages,
    required this.loadingContext,
    required this.onContext,
  });

  final StaffReportDetail detail;

  /// Null until the user asked for them.
  final List<ReportContextMessage>? messages;
  final bool loadingContext;
  final VoidCallback onContext;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final group = detail.group;
    final owner = detail.owner;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: _pagePadding,
      children: [
        if (group.tab == StaffReportTab.handled) ...[
          _Decision(group),
          const SizedBox(height: AppSpace.s3),
        ],
        _Content(detail),
        if (group.type == ReportTargetType.message)
          if (messages case final messages?)
            _Context(messages)
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton.text(
                l.s2305_context,
                key: const Key('report-context'),
                loading: loadingContext,
                onPressed: onContext,
              ),
            ),
        const SizedBox(height: AppSpace.s3),
        KeyValueBox(
          rows: [
            KeyValueRow(
              label: l.s2305_account,
              value: owner == null
                  ? l.s2305_accountGone
                  : owner.ageDays < 1
                  ? l.s2305_accountToday(owner.name)
                  : l.s2305_accountAge(owner.name, owner.ageDays),
              note: owner == null
                  ? null
                  : [
                      owner.verified ? l.s2305_verified : l.s2305_notVerified,
                      if (owner.locked)
                        switch (owner.lockedUntil) {
                          final until? => l.s2305_lockedUntil(
                            formatDayMonth(toVn(until)),
                          ),
                          null => l.s2305_locked,
                        },
                    ].join(' · '),
            ),
            if (owner != null)
              KeyValueRow(
                label: l.s2305_prior,
                value: l.s2305_priorCount(owner.priorActions),
              ),
          ],
        ),
        if (group.tab == StaffReportTab.open)
          if (switch (group.type) {
                ReportTargetType.event => l.s2305_eventDashboard,
                ReportTargetType.unknown => l.s2305_unknownDashboard,
                _ => null,
              }
              case final work?) ...[
            const SizedBox(height: AppSpace.s3),
            DashboardOnlyCard(body: work),
          ],
        const SizedBox(height: AppSpace.s4),
        _Heading(l.s2305_reporters(group.reporterCount)),
        for (final (i, entry) in detail.reports.indexed) ...[
          if (i > 0) const Divider(height: 1),
          _Reporter(entry),
        ],
      ],
    );
  }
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

class _Box extends StatelessWidget {
  const _Box({required this.children, this.marked = false});

  final List<Widget> children;
  final bool marked;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: marked ? scheme.error : scheme.outlineVariant,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

class _Decision extends StatelessWidget {
  const _Decision(this.group);

  final StaffReportRow group;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return _Box(
      children: [
        Text(switch (group.decidedAt) {
          final at? => l.s2305_decided(reportTime(at)),
          null => l.s2305_tabHandled,
        }, style: theme.textTheme.titleSmall),
        if (group.staffNote case final note?)
          Text(note, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

/// What was reported, then what is there now when that is not the same.
class _Content extends StatelessWidget {
  const _Content(this.detail);

  final StaffReportDetail detail;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final group = detail.group;
    final then = group.snapshot;
    final now = detail.current;
    final changed = now == null
        ? const <Widget>[]
        : _parts(
            context,
            ReportContent(
              name: now.name == then.name ? null : now.name,
              excerpt: now.excerpt == then.excerpt ? null : now.excerpt,
              imageUrl: now.imageUrl == then.imageUrl ? null : now.imageUrl,
            ),
          );
    final shown = _parts(context, then);
    return _Box(
      children: [
        Text(
          [
            ?group.ownerName,
            l.s2305_reportedAt(reportTime(group.firstAt)),
          ].join(' · '),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpace.s1),
        if (shown.isEmpty)
          Text(l.s2305_noExcerpt, style: theme.textTheme.bodyMedium)
        else
          ...shown,
        if (now == null) ...[
          const SizedBox(height: AppSpace.s2),
          Text(l.s2305_gone, style: theme.textTheme.bodySmall),
        ] else if (changed.isNotEmpty) ...[
          const SizedBox(height: AppSpace.s3),
          _Heading(l.s2305_now),
          ...changed,
        ],
      ],
    );
  }

  static List<Widget> _parts(BuildContext context, ReportContent content) {
    final theme = Theme.of(context);
    final photo = Uri.tryParse(content.imageUrl ?? '');
    return [
      if (content.name case final name?)
        Text(name, style: theme.textTheme.titleSmall),
      if (content.excerpt case final excerpt? when excerpt != content.name)
        Text(excerpt, style: theme.textTheme.bodyMedium),
      if (photo != null && (photo.isScheme('https') || photo.isScheme('http')))
        Padding(
          padding: const EdgeInsets.only(top: AppSpace.s2),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: EphemeralImage.public(
                url: photo,
                // Whole, so nothing is judged by a crop.
                fit: BoxFit.contain,
                semanticLabel: context.l10n.s2305_photo,
              ),
            ),
          ),
        ),
    ];
  }
}

class _Context extends StatelessWidget {
  const _Context(this.messages);

  final List<ReportContextMessage> messages;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpace.s3),
        _Heading(l.s2305_contextTitle),
        for (final m in messages) ...[
          const SizedBox(height: AppSpace.s2),
          MergeSemantics(
            child: _Box(
              marked: m.reported,
              children: [
                Text(
                  [
                    if (m.reported) l.s2305_contextReported,
                    if (m.kind != 'system')
                      m.senderName ?? l.s2305_contextUnknownSender,
                    reportTime(m.at),
                  ].join(' · '),
                  style: theme.textTheme.bodySmall,
                ),
                Text(switch (m) {
                  ReportContextMessage(deleted: true) => l.s2305_contextRemoved,
                  ReportContextMessage(kind: 'image') => l.s2305_contextImage,
                  ReportContextMessage(kind: 'location') =>
                    l.s2305_contextLocation,
                  _ => m.body ?? '',
                }, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// One person's report (mock `.crow`).
class _Reporter extends StatelessWidget {
  const _Reporter(this.entry);

  final ReportEntry entry;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.reporterName ?? l.s2305_contextUnknownSender,
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    [
                      violationReasonLabel(
                        ViolationReason.fromCode(entry.reason),
                        l,
                      ),
                      if (entry.newAccount) l.s2305_newAccount,
                    ].join(' · '),
                    style: theme.textTheme.bodySmall,
                  ),
                  if (entry.text case final text? when text.isNotEmpty)
                    Text(text, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Text(reportTime(entry.at), style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: AppSkeletonScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: _pagePadding,
        children: [
          AppSkeleton.card(),
          const SizedBox(height: AppSpace.s3),
          AppSkeleton.card(height: 96),
          for (var i = 0; i < 3; i++) ...[
            const SizedBox(height: AppSpace.s4),
            AppSkeleton.line(widthFactor: 0.6),
          ],
        ],
      ),
    ),
  );
}
