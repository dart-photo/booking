// lib/features/staff/disputes/staff_dispute_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/disputes/dispute.dart'
    show DisputeOutcome, DisputeOutcomeKind;
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_dispute.dart';
import 'package:photobooking/data/staff/staff_dispute_repository.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/features/disputes/dispute_entry.dart'
    show disputeReasonLabel;
import 'package:photobooking/features/staff/disputes/evidence_viewer.dart';
import 'package:photobooking/features/staff/disputes/staff_dispute_badges.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_text.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/dashboard_only_card.dart';
import 'package:photobooking/features/staff/widgets/staff_failure_text.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// S23.01, one dispute: read the case and ask both sides. Where the money
/// goes is decided on the dashboard. Lives inside `StaffGate`, which removes
/// it when the access is not open.
class StaffDisputeScreen extends ConsumerWidget {
  const StaffDisputeScreen({super.key, required this.disputeId});

  final String disputeId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null) return const SizedBox.shrink();
    final key = (uid: uid, disputeId: disputeId);
    return _Dispute(key: ValueKey(key), dispute: key);
  }
}

class _Dispute extends ConsumerStatefulWidget {
  const _Dispute({super.key, required this.dispute});

  final StaffDisputeKey dispute;

  @override
  ConsumerState<_Dispute> createState() => _DisputeState();
}

class _DisputeState extends ConsumerState<_Dispute> {
  late final _provider = staffDisputeProvider(widget.dispute);

  /// The answer, or the error, is shown from the provider's state.
  Future<void> _reload() async {
    if (!ref.read(_provider).isLoading) ref.invalidate(_provider);
    try {
      await ref.read(_provider.future);
    } on Object {
      return;
    }
  }

  Future<void> _pull() async {
    await _reload();
    if (!mounted) return;
    final error = ref.read(_provider).error;
    final text = error == null
        ? null
        : staffFailureText(context.l10n, staffFailureOf(error));
    if (text == null) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// The support thread of the dispute; [draft] waits in its reply box.
  Future<void> _openThread(String threadId, {String? draft}) async {
    await context.push<void>(
      '$staffHomePath/${StaffQueue.inbox.name}/'
      '${Uri.encodeComponent(threadId)}',
      extra: draft,
    );
    if (mounted) unawaited(_reload());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final value = ref.watch(_provider);
    final error = value.error;
    // Nothing stays on screen that the user may no longer read.
    final refused =
        error != null &&
        const {
          StaffFailure.forbidden,
          StaffFailure.handledElsewhere,
        }.contains(staffFailureOf(error));
    final detail = refused ? null : value.value;
    return StaffScaffold(
      code: ScreenCodes.staffDisputes,
      codeLabel: 'detail',
      title: detail == null
          ? l.s23_queueDisputes
          : l.s2306_disputeName(detail.dispute.code),
      error: error,
      body: AsyncView<StaffDisputeDetail>(
        // A refresh changes the case in place.
        value: detail != null
            ? AsyncData(detail)
            : error != null
            ? AsyncError(error, StackTrace.empty)
            : const AsyncLoading(),
        error: (context, error, _) => Center(
          child: ErrorState(
            message:
                staffFailureText(l, staffFailureOf(error)) ??
                errorMessage(error, l),
            onRetry: () => unawaited(_reload()),
          ),
        ),
        data: (context, detail) => Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: _pull,
                child: _Case(detail: detail),
              ),
            ),
            if (detail.threadId case final threadId?)
              AppFooterBar(
                child: _actions(threadId, open: detail.dispute.open),
              ),
          ],
        ),
      ),
    );
  }

  Widget _actions(String threadId, {required bool open}) {
    final l = context.l10n;
    final talk = AppButton.primary(
      l.s2301_talk,
      onPressed: () => unawaited(_openThread(threadId)),
    );
    // The thread closes with its dispute: nobody could answer.
    if (!open) return talk;
    final ask = AppButton.outline(
      l.s2301_askEvidence,
      onPressed: () =>
          unawaited(_openThread(threadId, draft: l.s2301_evidenceDraft)),
    );
    // Large text leaves no room side by side.
    return MediaQuery.textScalerOf(context).scale(1) > 1.3
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s2,
            children: [talk, ask],
          )
        : Row(
            spacing: AppSpace.s2,
            children: [
              Expanded(child: ask),
              Expanded(child: talk),
            ],
          );
  }
}

class _Case extends StatelessWidget {
  const _Case({required this.detail});

  final StaffDisputeDetail detail;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final d = detail.dispute;
    final reason = disputeReasonLabel(l, d.reason);
    final description = detail.description?.trim() ?? '';
    final outcome = detail.outcome;
    final parties = [
      if (detail.customerName case final name?) l.s2301_partyCustomer(name),
      if (detail.providerName case final name?) l.s2301_partyProvider(name),
    ].join(' · ');
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        StaffDisputeBadges(d),
        const SizedBox(height: AppSpace.s2),
        Text(d.title, style: theme.textTheme.titleMedium),
        Text(
          l.s2301_reason(
            reason.substring(0, 1).toLowerCase() + reason.substring(1),
          ),
          style: theme.textTheme.bodyMedium,
        ),
        if (parties.isNotEmpty) Text(parties, style: theme.textTheme.bodySmall),
        if (detail.awaitsSecondApproval) ...[
          const SizedBox(height: AppSpace.s3),
          EscrowNotice(
            icon: AppIcons.info,
            text: l.s2301_secondApproval,
            maxLines: null,
          ),
        ],
        if (outcome != null) ...[_Heading(l.s2301_outcome), _Outcome(outcome)],
        if (description.isNotEmpty) ...[
          _Heading(l.s2301_description),
          Text(description, style: theme.textTheme.bodyMedium),
        ],
        if (detail.evidenceFileIds.isNotEmpty) ...[
          _Heading(l.s2301_evidence),
          StaffEvidence(disputeId: d.id, fileIds: detail.evidenceFileIds),
        ],
        if (detail.milestones.isNotEmpty) ...[
          _Heading(l.s2301_money),
          MilestoneTable(
            lines: [
              for (final m in detail.milestones)
                MilestoneLine(
                  title: switch (m.index) {
                    1 => l.s2301_milestoneShoot,
                    2 => l.s2301_milestoneDelivery,
                    _ => l.s2301_milestoneWhole,
                  },
                  subtitle: _stateText(l, m.state),
                  amountVnd: m.amount,
                ),
            ],
          ),
        ],
        if (detail.alreadyRefunded > 0)
          Text(
            l.s2301_alreadyRefunded(formatMoney(detail.alreadyRefunded)),
            style: theme.textTheme.bodySmall,
          ),
        const SizedBox(height: AppSpace.s4),
        DashboardOnlyCard(body: l.s2301_dashboardBody),
      ],
    );
  }

  static String _stateText(AppLocalizations l, StaffMilestoneState state) =>
      switch (state) {
        StaffMilestoneState.held => l.s2301_stateHeld,
        StaffMilestoneState.disputed => l.s2301_stateDisputed,
        StaffMilestoneState.released => l.s2301_stateReleased,
        StaffMilestoneState.paidOut => l.s2301_statePaidOut,
        StaffMilestoneState.refunded => l.s2301_stateRefunded,
      };
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s4, bottom: AppSpace.s2),
    child: Semantics(
      header: true,
      child: Text(text, style: Theme.of(context).textTheme.titleSmall),
    ),
  );
}

/// What was decided on the dashboard, in the server's own amounts.
class _Outcome extends ConsumerWidget {
  const _Outcome(this.outcome);

  final DisputeOutcome outcome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    return KeyValueBox(
      rows: [
        KeyValueRow(
          label: l.s2301_outcome,
          value: switch (outcome.kind) {
            DisputeOutcomeKind.release => l.s2301_outcomeRelease,
            DisputeOutcomeKind.refund => l.s2301_outcomeRefund,
            DisputeOutcomeKind.split => l.s2301_outcomeSplit(
              outcome.refundPercent,
            ),
          },
        ),
        if (outcome.refundAmount > 0)
          KeyValueRow(
            label: l.s2301_toCustomer,
            value: formatMoney(outcome.refundAmount),
          ),
        if (outcome.releaseAmount > 0)
          KeyValueRow(
            label: l.s2301_toProvider,
            value: formatMoney(outcome.releaseAmount),
          ),
        KeyValueRow(
          label: l.s2301_decidedAt,
          value: staffMessageTime(
            outcome.decidedAt,
            ref.watch(clockProvider)(),
          ),
        ),
        if (outcome.note.isNotEmpty)
          KeyValueRow(label: l.s2301_note, value: outcome.note),
      ],
    );
  }
}
