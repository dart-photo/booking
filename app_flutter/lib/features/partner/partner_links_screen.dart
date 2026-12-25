// lib/features/partner/partner_links_screen.dart
// S08.12: /me/partners — photographer / studio manages linked partners,
// invites a partner by ID, or ends/revokes a link.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/partner/partner_providers.dart';
import 'package:photobooking/data/partner/partner_repository.dart';
import 'package:photobooking/features/partner/partner_format.dart';
import 'package:photobooking/features/partner/partner_profile_screen.dart';

class PartnerLinksScreen extends ConsumerWidget {
  const PartnerLinksScreen({super.key});

  Future<void> _openInviteSheet(BuildContext context, WidgetRef ref) async {
    final l = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final controller = TextEditingController();
    var sending = false;

    final sent = await showAppSheet<bool>(
      context,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final theme = Theme.of(sheetContext);
          return Padding(
            padding: const EdgeInsets.all(AppSpace.s4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.s0812_inviteSheetTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpace.s3),
                TextField(
                  key: const Key('partner-invite-id-input'),
                  controller: controller,
                  decoration: InputDecoration(
                    labelText: l.s0812_partnerIdLabel,
                    hintText: l.s0812_partnerIdHint,
                  ),
                ),
                const SizedBox(height: AppSpace.s4),
                AppButton.primary(
                  l.s0812_sendInvite,
                  key: const Key('partner-invite-submit'),
                  loading: sending,
                  onPressed: sending
                      ? null
                      : () async {
                          final id = controller.text.trim();
                          if (id.isEmpty) return;
                          setSheetState(() => sending = true);
                          try {
                            await ref
                                .read(partnerRepositoryProvider)
                                .invite(partnerId: id);
                            if (sheetContext.mounted) {
                              Navigator.of(sheetContext).pop(true);
                            }
                          } on Object {
                            if (sheetContext.mounted) {
                              setSheetState(() => sending = false);
                              ScaffoldMessenger.of(sheetContext).showSnackBar(
                                SnackBar(content: Text(l.s0812_errorGeneric)),
                              );
                            }
                          }
                        },
                ),
              ],
            ),
          );
        },
      ),
    );
    controller.dispose();
    if (sent == true && context.mounted) {
      ref.invalidate(myPartnerLinksProvider);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.s0812_inviteSentToast)));
    }
  }

  Future<void> _endLink(
    BuildContext context,
    WidgetRef ref,
    PartnerLink link,
  ) async {
    final l = context.l10n;
    final name = link.partnerName ?? link.partnerId;
    final ok = await showConfirmSheet(
      context,
      title: l.s0812_endLinkTitle(name),
      body: l.s0812_endLinkBody,
      confirmLabel: link.status == PartnerLinkStatus.invited
          ? l.s0812_revokeInvite
          : l.s0811_endLink,
      keepLabel: 'Giữ lại',
      danger: true,
      onConfirm: () =>
          ref.read(partnerRepositoryProvider).end(linkId: link.id),
    );
    if (!ok || !context.mounted) return;
    ref.invalidate(myPartnerLinksProvider);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.s0811_linkEndedToast)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final linksAsync = ref.watch(myPartnerLinksProvider);

    return ScreenCode(
      ScreenCodes.partnerLinks,
      child: AuroraBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(l.s0812_title)),
          body: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: AsyncView<List<PartnerLink>>(
                    value: linksAsync,
                    onRetry: () => ref.invalidate(myPartnerLinksProvider),
                    skeleton: (_) => Padding(
                      padding: const EdgeInsets.all(AppSpace.s4),
                      child: AppSkeleton.card(height: 88),
                    ),
                    isEmpty: (list) => list.every(
                      (e) =>
                          e.status != PartnerLinkStatus.active &&
                          e.status != PartnerLinkStatus.invited,
                    ),
                    empty: (_) => Padding(
                      padding: const EdgeInsets.all(AppSpace.s4),
                      child: EmptyState(
                        title: l.s0812_emptyTitle,
                        body: l.s0812_emptyBody,
                      ),
                    ),
                    data: (context, all) {
                      final open = [
                        for (final link in all)
                          if (link.status == PartnerLinkStatus.active ||
                              link.status == PartnerLinkStatus.invited)
                            link,
                      ];
                      return ListView(
                        padding: const EdgeInsets.all(AppSpace.s4),
                        children: [
                          Text(
                            l.s0812_intro,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpace.s3),
                          for (final link in open) ...[
                            _PartnerLinkCard(
                              link: link,
                              onEnd: () => _endLink(context, ref, link),
                            ),
                            const SizedBox(height: AppSpace.s2),
                          ],
                        ],
                      );
                    },
                  ),
                ),
                AppFooterBar(
                  child: AppButton.primary(
                    l.s0812_inviteAction,
                    key: const Key('partner-links-invite'),
                    onPressed: () => _openInviteSheet(context, ref),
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

class _PartnerLinkCard extends StatelessWidget {
  const _PartnerLinkCard({required this.link, required this.onEnd});

  final PartnerLink link;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = link.partnerName ?? link.partnerId;
    final kind = link.partnerKind;
    final isInvited = link.status == PartnerLinkStatus.invited;

    return GlassCard(
      key: Key('partner-link-${link.id}'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppAvatar(
                  name: name,
                  url: link.partnerAvatarUrl,
                  size: AppAvatarSize.sm,
                ),
                const SizedBox(width: AppSpace.s2h),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (kind != null) partnerKindLabel(l, kind),
                          isInvited
                              ? l.s0812_statusInvited
                              : l.s0812_statusActive,
                        ].join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isInvited
                              ? scheme.onSurfaceVariant
                              : scheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: Key('partner-link-end-${link.id}'),
                onPressed: onEnd,
                style: TextButton.styleFrom(
                  foregroundColor: scheme.error,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s2,
                    vertical: AppSpace.s1,
                  ),
                  minimumSize: const Size(48, 36),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: Text(isInvited ? l.s0812_revokeInvite : l.s0811_endLink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
