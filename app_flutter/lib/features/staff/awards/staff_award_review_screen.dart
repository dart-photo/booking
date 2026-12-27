// lib/features/staff/awards/staff_award_review_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/contact/external_launcher.dart';
import 'package:photobooking/data/staff/staff_award.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';
import 'package:photobooking/features/staff/awards/award_note_sheet.dart';
import 'package:photobooking/features/staff/awards/staff_award_controller.dart';
import 'package:photobooking/features/staff/widgets/dashboard_only_card.dart';
import 'package:photobooking/features/staff/widgets/staff_failure_text.dart';
import 'package:photobooking/features/staff/widgets/staff_file_viewer.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

/// Opens the links of a claim. Competitions still have plain `http` pages;
/// `StaffAward.links` has let nothing but web links through.
final proofLinkLauncherProvider = Provider<ExternalLauncher>(
  (_) => const UrlLauncherExternalLauncher(allowHttp: true),
);

/// The approved award that brings the artist tier, as the server counts.
const _tierAward = 3;

/// S23.07 "Duyệt giải thưởng": one award after the other, the longest waiting
/// first. Lives inside `StaffGate`, which removes it when the access is not
/// open.
class StaffAwardReviewScreen extends ConsumerWidget {
  const StaffAwardReviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).value?.uid;
    return uid == null
        ? const SizedBox.shrink()
        : _Walk(key: ValueKey(uid), uid: uid);
  }
}

class _Walk extends ConsumerStatefulWidget {
  const _Walk({super.key, required this.uid});

  final String uid;

  @override
  ConsumerState<_Walk> createState() => _WalkState();
}

class _WalkState extends ConsumerState<_Walk> {
  late final _provider = staffAwardReviewProvider(widget.uid);

  StaffAwardController get _controller => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    // Reading changes providers, which a build may not do.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_controller.load());
    });
  }

  /// Above the footer: the next award can be decided while it shows.
  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(
          AppSpace.s4,
          0,
          AppSpace.s4,
          AppSpace.s16 * (_stacked ? 3 : 1.5),
        ),
      ),
    );

  /// Large text leaves no room for the buttons side by side.
  bool get _stacked => MediaQuery.textScalerOf(context).scale(1) > 1.3;

  /// Sends, and says what it came to once the walk has moved on.
  Future<StaffAwardAnswer?> _decide(
    StaffAwardAction action, {
    String? note,
  }) async {
    final answer = await _controller.decide(action, note: note);
    if (answer == null || !mounted) return answer;
    final l = context.l10n;
    switch (answer.outcome) {
      case StaffAwardOutcome.done:
        _say(switch (answer.action) {
          StaffAwardAction.approve => l.s2307_approved,
          StaffAwardAction.needsInfo => l.s2307_needsInfoDone,
          StaffAwardAction.reject => l.s2307_rejected,
        });
      case StaffAwardOutcome.handledElsewhere:
        _say(l.s23_handled);
      case StaffAwardOutcome.own:
        _say(l.s2307_own);
      case StaffAwardOutcome.notSent ||
          StaffAwardOutcome.unconfirmed ||
          StaffAwardOutcome.failed:
        break;
    }
    return answer;
  }

  Future<void> _approve() async {
    if (!ref.read(_provider).proofSeen) {
      final l = context.l10n;
      final sure = await showConfirmSheet(
        context,
        title: l.s2307_unseenTitle,
        body: l.s2307_unseenBody,
        confirmLabel: l.s2307_unseenOk,
        keepLabel: l.s2307_unseenKeep,
        danger: false,
      );
      if (!sure || !mounted) return;
      _controller.markProofSeen();
    }
    final answer = await _decide(StaffAwardAction.approve);
    if (answer == null || !mounted) return;
    if (answer.outcome == StaffAwardOutcome.notSent) {
      _say(context.l10n.s2307_notSent);
    } else {
      await reportStaffFailure(context, ref, answer.error);
    }
  }

  Future<void> _askNote(StaffAwardAction action, String title) =>
      showAwardNoteSheet(
        context,
        title: title,
        send: (note) => _decide(action, note: note),
      );

  Future<void> _openLink(Uri link) async {
    final opened = await ref.read(proofLinkLauncherProvider).open(link);
    if (!mounted) return;
    opened ? _controller.markProofSeen() : _say(context.l10n.s2307_linkFailed);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final state = ref.watch(_provider);
    final award = state.award;
    final queue = state.queue;
    final error = state.error;
    return StaffScaffold(
      code: ScreenCodes.staffAwardReviews,
      title: l.s2307_title,
      error: error,
      action: queue == null || state.finished
          ? null
          : Text(
              l.s2307_counter(state.index + 1, queue.length),
              key: const Key('staff-award-counter'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
      body: state.finished
          ? EmptyState(title: l.s2307_empty)
          : AsyncView<StaffAward>(
              key: ValueKey(state.index),
              value: award != null
                  ? AsyncData(award)
                  : error != null
                  ? AsyncError(error, StackTrace.empty)
                  : const AsyncLoading(),
              onRetry: () => unawaited(_controller.load()),
              data: (context, award) => Column(
                children: [
                  Expanded(
                    child: _Claim(
                      award: award,
                      onSeen: _controller.markProofSeen,
                      onLink: (link) => unawaited(_openLink(link)),
                    ),
                  ),
                  AppFooterBar(
                    child: award.status == StaffAwardStatus.pending
                        ? _decisions(state)
                        : _Decided(
                            status: award.status,
                            onNext: _controller.next,
                          ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _decisions(StaffAwardReviewState state) {
    final l = context.l10n;
    VoidCallback? on(Future<void> Function() action) =>
        state.busy ? null : () => unawaited(action());
    final reject = AppButton.outline(
      l.s2307_reject,
      onPressed: on(() => _askNote(StaffAwardAction.reject, l.s2307_reject)),
    );
    final needsInfo = AppButton.outline(
      l.s2307_needsInfo,
      onPressed: on(
        () => _askNote(StaffAwardAction.needsInfo, l.s2307_needsInfo),
      ),
    );
    final approve = AppButton.primary(
      l.s2307_approve,
      loading: state.busy,
      onPressed: on(_approve),
    );
    if (_stacked) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          approve,
          Row(
            spacing: AppSpace.s2,
            children: [
              Expanded(child: reject),
              Expanded(child: needsInfo),
            ],
          ),
        ],
      );
    }
    return Row(
      spacing: AppSpace.s2,
      children: [
        Expanded(child: reject),
        Expanded(child: needsInfo),
        Expanded(child: approve),
      ],
    );
  }
}

/// What is claimed, by whom, and the proofs.
class _Claim extends StatelessWidget {
  const _Claim({
    required this.award,
    required this.onSeen,
    required this.onLink,
  });

  final StaffAward award;
  final VoidCallback onSeen;
  final ValueChanged<Uri> onLink;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final result = award.result;
    final work = award.workTitle?.trim() ?? '';
    final category = award.category?.trim() ?? '';
    final applicant = award.applicantName?.trim() ?? '';
    final reachesTier =
        award.individual && award.approvedCount + 1 == _tierAward;
    return ListView(
      padding: const EdgeInsets.all(AppSpace.s4),
      children: [
        Semantics(
          header: true,
          child: Text(
            l.s2307_name(award.competition, '${award.year}'),
            style: theme.textTheme.titleMedium,
          ),
        ),
        Text(
          [
            if (category.isNotEmpty) category,
            if (result != null) awardResultTitle(l, result),
            if (work.isNotEmpty) l.s2307_work(work),
          ].join(' · '),
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpace.s4),
        KeyValueBox(
          rows: [
            KeyValueRow(
              label: l.s2307_applicant,
              value: applicant.isEmpty ? l.s2306_noName : applicant,
              note: l.s2307_approvedCount(award.approvedCount),
            ),
            KeyValueRow(
              label: l.s2307_proofs,
              value: l.s2307_proofCount(award.files.length, award.links.length),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        if (award.files.any((f) => f.isImage))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpace.s3),
            child: Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                for (final (i, file) in award.files.indexed)
                  if (file.isImage)
                    StaffFileTile(
                      key: Key('staff-award-file-$i'),
                      kind: StaffFileKind.awardProof,
                      entityId: award.id,
                      fileId: file.id,
                      name: l.s2307_proofFile(i + 1),
                      onOpened: onSeen,
                    ),
              ],
            ),
          ),
        for (final (i, file) in award.files.indexed)
          if (!file.isImage)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(AppIcons.description),
              title: Text(l.s2307_proofFile(i + 1)),
              subtitle: Text(l.s23_openOnDashboard),
            ),
        for (final (i, link) in award.links.indexed)
          ListTile(
            key: Key('staff-award-link-$i'),
            contentPadding: EdgeInsets.zero,
            leading: const AppIcon(AppIcons.link),
            title: Text(link.host),
            onTap: () => onLink(link),
          ),
        if (reachesTier) ...[
          const SizedBox(height: AppSpace.s3),
          _TierCard(count: _tierAward, verified: award.verified),
        ],
      ],
    );
  }
}

/// Mock `.card` "Giải thứ 3": what approving leads to.
class _TierCard extends StatelessWidget {
  const _TierCard({required this.count, required this.verified});

  final int count;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(AppIcons.award, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.s2307_nth(count), style: theme.textTheme.titleSmall),
                  Text(
                    verified ? l.s2307_tierVerified : l.s2307_tierUnverified,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// In place of the buttons when a colleague decided before the award loaded.
class _Decided extends StatelessWidget {
  const _Decided({required this.status, required this.onNext});

  final StaffAwardStatus status;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        if (status == StaffAwardStatus.approved)
          DashboardOnlyCard(body: l.s2307_undoOnWeb)
        else
          Text(l.s23_handled, textAlign: TextAlign.center),
        AppButton.outline(l.s2307_next, onPressed: onNext),
      ],
    );
  }
}
