// lib/features/money/normalisation_screen.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/money/money_providers.dart';
import 'package:photobooking/data/money/normalisation.dart';
import 'package:photobooking/features/money/proposal_confirm_sheet.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Where the checklist sends a user for an unmet item; null for a code the
/// app has no flow for.
String? normalisationItemRoute(String code) => switch (code) {
  NormalisationCodes.phoneVerified =>
    '/verify/phone?returnTo=${Uri.encodeComponent(normalisationPath)}',
  NormalisationCodes.payoutAccount => '/work/earnings/account',
  _ => null,
};

const normalisationPath = '/money/normalisation';

String _itemTitle(AppLocalizations l, String code) => switch (code) {
  NormalisationCodes.phoneVerified => l.normalisationItemPhone,
  NormalisationCodes.payoutAccount => l.normalisationItemPayout,
  _ => l.normalisationItemOther,
};

String _itemAction(AppLocalizations l, String code) => switch (code) {
  NormalisationCodes.phoneVerified => l.normalisationActionPhone,
  NormalisationCodes.payoutAccount => l.normalisationActionPayout,
  _ => l.normalisationItemOther,
};

/// S22.06 "Chuẩn hoá dữ liệu" at `/money/normalisation`: the free orders left,
/// each requirement (met, or met by staff), the data staff entered that waits
/// for the owner, and one primary action: the first unmet item's flow. Opened
/// from a refused order (`normalisation_required`) and from the S04.03 badge.
class NormalisationScreen extends ConsumerWidget {
  const NormalisationScreen({super.key});

  Future<void> _review(
    BuildContext context,
    NormalisationProposal proposal,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l10n;
    final answer = await showProposalConfirmSheet(context, proposal);
    final text = switch (answer) {
      ProposalAnswer.confirmed => l.normalisationConfirmed,
      ProposalAnswer.rejected => l.normalisationRejected,
      null => null,
    };
    if (text != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final status = ref.watch(myNormalisationProvider);
    final proposals = ref.watch(myNormalisationProposalsProvider);
    final pending = [
      for (final p in proposals.value ?? const <NormalisationProposal>[])
        if (p.isPending) p,
    ];
    final firstUnmet = status.value?.items
        .where((i) => !i.met && normalisationItemRoute(i.code) != null)
        .firstOrNull;
    return ScreenCode(
      ScreenCodes.normalisation,
      child: AuroraBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            leading: IconButton(
              tooltip: l.normalisationBack,
              icon: const AppIcon(AppIcons.back),
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/settings'),
            ),
            title: Text(l.normalisationTitle),
          ),
          body: AsyncView<NormalisationStatus?>(
            value: status,
            skeleton: (_) => const _Skeleton(),
            error: (_, _, _) => ErrorState(
              message: l.normalisationLoadError,
              onRetry: () => ref.invalidate(myNormalisationProvider),
            ),
            data: (_, s) => s == null
                ? const SizedBox.shrink()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.s4,
                      AppSpace.s2,
                      AppSpace.s4,
                      AppSpace.s6,
                    ),
                    children: [
                      _Header(status: s),
                      const SizedBox(height: AppSpace.s4),
                      Text(
                        l.normalisationItemsTitle,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: AppSpace.s2),
                      for (final item in s.items) ...[
                        _ItemRow(item: item),
                        const SizedBox(height: AppSpace.s2),
                      ],
                      if (pending.isNotEmpty) ...[
                        const SizedBox(height: AppSpace.s2),
                        Text(
                          l.normalisationProposalsTitle,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: AppSpace.s2),
                        for (final p in pending) ...[
                          _ProposalRow(
                            proposal: p,
                            onTap: () => _review(context, p),
                          ),
                          const SizedBox(height: AppSpace.s2),
                        ],
                      ],
                      if (firstUnmet != null) ...[
                        const SizedBox(height: AppSpace.s4),
                        AppButton.primary(
                          _itemAction(l, firstUnmet.code),
                          key: const Key('normalisation-action'),
                          onPressed: () => context.push(
                            normalisationItemRoute(firstUnmet.code)!,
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

class _Header extends StatelessWidget {
  const _Header({required this.status});
  final NormalisationStatus status;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final allMet = status.items.every((i) => i.met);
    final text = status.gateActive
        ? l.normalisationGateActive
        : allMet
        ? l.normalisationAllDone
        : l.normalisationIntro;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (status.freeOrdersLeft > 0)
          Text(
            l.freeOrdersLeft(status.freeOrdersLeft),
            key: const Key('normalisation-free-left'),
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        const SizedBox(height: AppSpace.s1),
        Text(text, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});
  final NormalisationItem item;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ok = dark ? AppColorsDark.success : AppColors.success;
    final quiet = dark
        ? AppColorsDark.foregroundSecondary
        : AppColors.foregroundSecondary;
    final sub = !item.met
        ? l.normalisationUnmet
        : item.via == 'staff'
        ? l.normalisationViaStaff
        : l.normalisationMet;
    return MergeSemantics(
      child: Row(
        children: [
          AppIcon(
            item.met ? AppIcons.checkCircle : AppIcons.radioOff,
            color: item.met ? ok : quiet,
          ),
          const SizedBox(width: AppSpace.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _itemTitle(l, item.code),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  sub,
                  key: Key('normalisation-item-${item.code}-status'),
                  style: theme.textTheme.bodySmall?.copyWith(color: quiet),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProposalRow extends StatelessWidget {
  const _ProposalRow({required this.proposal, required this.onTap});
  final NormalisationProposal proposal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        key: Key('normalisation-proposal-${proposal.id}'),
        title: Text(
          proposal.code == NormalisationCodes.payoutAccount
              ? l.normalisationProposalPayout
              : l.normalisationProposalOther,
        ),
        subtitle: Text(
          l.normalisationProposalReview,
          style: theme.textTheme.bodySmall,
        ),
        trailing: const AppIcon(AppIcons.chevron),
        onTap: onTap,
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(AppSpace.s4),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppSkeleton.line(width: 160),
        const SizedBox(height: AppSpace.s4),
        for (var i = 0; i < 2; i++) ...[
          AppSkeleton.box(height: 40),
          const SizedBox(height: AppSpace.s2),
        ],
      ],
    ),
  );
}
