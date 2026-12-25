// lib/features/money/proposal_confirm_sheet.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/earnings/vn_banks.dart';
import 'package:photobooking/data/money/money_providers.dart';
import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// How the owner answered a staff proposal.
enum ProposalAnswer { confirmed, rejected }

/// The user line for a failed confirm or reject; never the raw code.
String normalisationErrorText(AppLocalizations l, Object error) =>
    switch (error) {
      NormalisationException(error: NormalisationError.notEligible) =>
        l.normalisationErrorExpired,
      NormalisationException(error: NormalisationError.notFound) =>
        l.normalisationErrorNotFound,
      NormalisationException(error: NormalisationError.conflict) =>
        l.normalisationErrorConflict,
      _ => l.normalisationErrorGeneric,
    };

/// Opens the confirmation sheet of [proposal] (S22.06): what staff entered,
/// masked, with "Xác nhận" (primary) and a red "Không đúng, từ chối". Resolves
/// to the owner's answer, or null when the sheet was closed without one.
Future<ProposalAnswer?> showProposalConfirmSheet(
  BuildContext context,
  NormalisationProposal proposal,
) => showAppSheet<ProposalAnswer>(
  context,
  builder: (_) => ProposalConfirmSheet(proposal: proposal),
);

class ProposalConfirmSheet extends ConsumerStatefulWidget {
  const ProposalConfirmSheet({super.key, required this.proposal});

  final NormalisationProposal proposal;

  @override
  ConsumerState<ProposalConfirmSheet> createState() =>
      _ProposalConfirmSheetState();
}

class _ProposalConfirmSheetState extends ConsumerState<ProposalConfirmSheet> {
  /// One key per sheet: a retry after a lost answer replays, not repeats.
  final String _key = newUlid();
  bool _busy = false;
  Object? _error;

  /// The proposal is no longer pending: nothing left to answer.
  bool get _gone => switch (_error) {
    NormalisationException(error: NormalisationError.notEligible) => true,
    NormalisationException(error: NormalisationError.notFound) => true,
    _ => false,
  };

  Future<void> _run(
    Future<Object?> Function() call,
    ProposalAnswer answer,
  ) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await call();
      if (mounted) Navigator.of(context).pop(answer);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  void _confirm() => _run(
    () => ref
        .read(normalisationRepositoryProvider)
        .confirm(widget.proposal.id, idempotencyKey: _key),
    ProposalAnswer.confirmed,
  );

  void _reject() => _run(
    () => ref.read(normalisationRepositoryProvider).reject(widget.proposal.id),
    ProposalAnswer.rejected,
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final quiet = theme.textTheme.bodySmall?.copyWith(
      color: dark
          ? AppColorsDark.foregroundSecondary
          : AppColors.foregroundSecondary,
    );
    final errorInk = dark ? AppColorsDark.error : AppColors.error;
    final preview = widget.proposal.preview;
    final isPayout = widget.proposal.code == NormalisationCodes.payoutAccount;
    final bankCode = preview['bankCode'];
    final bank = bankCode == null
        ? null
        : vnBanks.where((b) => b.code == bankCode).firstOrNull;
    final last4 = preview['accountLast4'];
    final holder = preview['holderName'];
    return PopScope(
      canPop: !_busy,
      child: ScreenCode(
        ScreenCodes.normalisation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            0,
            AppSpace.s4,
            AppSpace.s4,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        l.normalisationConfirmTitle,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('proposal-close'),
                    tooltip: l.normalisationClose,
                    icon: const AppIcon(AppIcons.close),
                    onPressed: _busy ? null : () => Navigator.of(context).pop(),
                  ),
                ],
              ),
              const SizedBox(height: AppSpace.s2),
              if (isPayout)
                KeyValueBox(
                  rows: [
                    if (bank != null || bankCode != null)
                      KeyValueRow(
                        label: l.normalisationBank,
                        value: bank?.shortName ?? bankCode!,
                      ),
                    if (last4 != null)
                      KeyValueRow(
                        label: l.normalisationAccountNumber,
                        value: '•••• $last4',
                      ),
                    if (holder != null)
                      KeyValueRow(label: l.normalisationHolder, value: holder),
                  ],
                )
              else
                Text(l.normalisationProposalOther),
              const SizedBox(height: AppSpace.s2),
              Text(l.normalisationConfirmNote, style: quiet),
              if (isPayout) ...[
                const SizedBox(height: AppSpace.s1),
                Text(l.normalisationPayoutDelay, style: quiet),
              ],
              const SizedBox(height: AppSpace.s3),
              if (_error case final error?) ...[
                Semantics(
                  liveRegion: true,
                  child: Text(
                    normalisationErrorText(l, error),
                    key: const Key('proposal-error'),
                    style: theme.textTheme.bodySmall?.copyWith(color: errorInk),
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
              ],
              AppButton.primary(
                l.normalisationConfirmAction,
                key: const Key('proposal-confirm'),
                loading: _busy,
                onPressed: _busy || _gone ? null : _confirm,
              ),
              const SizedBox(height: AppSpace.s2),
              AppButton.danger(
                l.normalisationRejectAction,
                key: const Key('proposal-reject'),
                onPressed: _busy || _gone ? null : _reject,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
