// lib/features/partner/partner_profile_screen.dart
// S08.11: /me/partner — register or edit partner profile, view verification /
// suspension status, navigate to own add-ons & earnings, respond to invites,
// and manage active photographer links.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/partner/partner_providers.dart';
import 'package:photobooking/data/partner/partner_repository.dart';
import 'package:photobooking/features/partner/partner_format.dart';

final myPartnerProfileProvider = FutureProvider.autoDispose<PartnerProfile?>(
  (ref) => ref.watch(partnerRepositoryProvider).getMyProfile(),
);

final myPartnerLinksProvider = StreamProvider.autoDispose<List<PartnerLink>>(
  (ref) => ref.watch(partnerRepositoryProvider).watchLinks(),
);

class PartnerProfileScreen extends ConsumerStatefulWidget {
  const PartnerProfileScreen({super.key});

  @override
  ConsumerState<PartnerProfileScreen> createState() =>
      _PartnerProfileScreenState();
}

class _PartnerProfileScreenState extends ConsumerState<PartnerProfileScreen> {
  PartnerKind _kind = PartnerKind.makeup;
  final _headline = TextEditingController();
  bool _hydrated = false;
  bool _saving = false;
  String? _busyLinkId;

  @override
  void dispose() {
    _headline.dispose();
    super.dispose();
  }

  void _hydrate(PartnerProfile? profile) {
    if (_hydrated || profile == null) return;
    _hydrated = true;
    _kind = profile.kind;
    _headline.text = profile.headline ?? '';
  }

  void _say(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    final l = context.l10n;
    try {
      await ref
          .read(partnerRepositoryProvider)
          .becomePartner(
            kind: _kind,
            headline: _headline.text.trim().isEmpty
                ? null
                : _headline.text.trim(),
          );
      ref.invalidate(myPartnerProfileProvider);
      _say(l.s0811_savedToast);
    } on Object {
      _say(l.s0812_errorGeneric);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _respond(PartnerLink link, bool accept) async {
    if (_busyLinkId != null) return;
    setState(() => _busyLinkId = link.id);
    final l = context.l10n;
    try {
      await ref
          .read(partnerRepositoryProvider)
          .respond(linkId: link.id, accept: accept);
      ref.invalidate(myPartnerLinksProvider);
      _say(accept ? l.s0811_linkAcceptedToast : l.s0811_linkDeclinedToast);
    } on Object {
      _say(l.s0812_errorGeneric);
    } finally {
      if (mounted) setState(() => _busyLinkId = null);
    }
  }

  Future<void> _endLink(PartnerLink link) async {
    final l = context.l10n;
    final name = link.photographerName ?? link.photographerId;
    final ok = await showConfirmSheet(
      context,
      title: l.s0811_endLinkTitle(name),
      body: l.s0811_endLinkBody,
      confirmLabel: l.s0811_endLink,
      keepLabel: 'Giữ lại',
      danger: true,
      onConfirm: () =>
          ref.read(partnerRepositoryProvider).end(linkId: link.id),
    );
    if (!ok || !mounted) return;
    ref.invalidate(myPartnerLinksProvider);
    _say(l.s0811_linkEndedToast);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final profileAsync = ref.watch(myPartnerProfileProvider);
    final linksAsync = ref.watch(myPartnerLinksProvider);

    profileAsync.whenData(_hydrate);

    final profile = profileAsync.value;
    final links = linksAsync.value ?? const <PartnerLink>[];
    final invited = [
      for (final link in links)
        if (link.status == PartnerLinkStatus.invited) link,
    ];
    final active = [
      for (final link in links)
        if (link.status == PartnerLinkStatus.active) link,
    ];

    return ScreenCode(
      ScreenCodes.partnerProfile,
      child: AuroraBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(l.s0811_title)),
          body: SafeArea(
            top: false,
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    children: [
                      if (profile != null) ...[
                        _StatusBanner(profile: profile),
                        const SizedBox(height: AppSpace.s3),
                      ],
                      GlassCard(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpace.s4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                l.s0811_kindLabel,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: AppSpace.s2),
                              Wrap(
                                spacing: AppSpace.s2,
                                runSpacing: AppSpace.s2,
                                children: [
                                  for (final kind in PartnerKind.values)
                                    AppChip(
                                      key: Key('partner-kind-${kind.name}'),
                                      label: partnerKindLabel(l, kind),
                                      selected: _kind == kind,
                                      enabled: !_saving,
                                      onChanged: (_) =>
                                          setState(() => _kind = kind),
                                    ),
                                ],
                              ),
                              const SizedBox(height: AppSpace.s3),
                              TextField(
                                key: const Key('partner-headline-input'),
                                controller: _headline,
                                maxLength: 120,
                                decoration: InputDecoration(
                                  labelText: l.s0811_headlineLabel,
                                  hintText: l.s0811_headlineHint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (profile != null) ...[
                        const SizedBox(height: AppSpace.s3),
                        GlassCard(
                          child: Column(
                            children: [
                              ListTile(
                                key: const Key('partner-my-addons'),
                                leading: const AppIcon(AppIcons.addCircle),
                                title: Text(l.s0811_myAddons),
                                trailing: const AppIcon(AppIcons.chevron),
                                onTap: () => context.push('/me/addons'),
                              ),
                              const Divider(height: 1),
                              ListTile(
                                key: const Key('partner-my-earnings'),
                                leading: const AppIcon(AppIcons.wallet),
                                title: Text(l.s0811_myEarnings),
                                trailing: const AppIcon(AppIcons.chevron),
                                onTap: () => context.push('/work/earnings'),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (invited.isNotEmpty) ...[
                        const SizedBox(height: AppSpace.s4),
                        Text(
                          l.s0811_invitesTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpace.s2),
                        for (final link in invited) ...[
                          _InviteCard(
                            link: link,
                            busy: _busyLinkId == link.id,
                            onAccept: () => _respond(link, true),
                            onDecline: () => _respond(link, false),
                          ),
                          const SizedBox(height: AppSpace.s2),
                        ],
                      ],
                      if (active.isNotEmpty) ...[
                        const SizedBox(height: AppSpace.s4),
                        Text(
                          l.s0811_activeLinksTitle,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpace.s2),
                        for (final link in active) ...[
                          _ActivePhotographerCard(
                            link: link,
                            onEnd: () => _endLink(link),
                          ),
                          const SizedBox(height: AppSpace.s2),
                        ],
                      ],
                    ],
                  ),
                ),
                AppFooterBar(
                  child: AppButton.primary(
                    l.s0811_saveProfile,
                    key: const Key('partner-save-profile'),
                    loading: _saving,
                    onPressed: _saving ? null : _save,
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

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.profile});

  final PartnerProfile profile;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (profile.suspended) {
      return GlassCard(
        key: const Key('partner-suspended-banner'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(AppIcons.warning, color: scheme.error),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.s0811_suspendedBanner,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (profile.suspendedReason case final reason?) ...[
                      const SizedBox(height: 2),
                      Text(reason, style: theme.textTheme.bodySmall),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (profile.verified) {
      return GlassCard(
        key: const Key('partner-verified-banner'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s3),
          child: Row(
            children: [
              AppIcon(AppIcons.checkCircle, color: scheme.primary),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Text(
                  l.s0811_verifiedBanner,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return GlassCard(
      key: const Key('partner-unverified-banner'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIcon(AppIcons.info, color: scheme.onSurfaceVariant),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    l.s0811_unverifiedBanner,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s2),
            Align(
              alignment: Alignment.centerRight,
              child: AppButton.outline(
                l.s0811_verifyAction,
                size: AppButtonSize.small,
                onPressed: () => context.push('/verify/photographer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.link,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
  });

  final PartnerLink link;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final name = link.photographerName ?? link.photographerId;
    return GlassCard(
      key: Key('partner-invite-${link.id}'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AppAvatar(
                  name: name,
                  url: link.photographerAvatarUrl,
                  size: AppAvatarSize.sm,
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s2),
            Row(
              children: [
                Expanded(
                  child: AppButton.outline(
                    l.s0811_declineInvite,
                    key: Key('partner-decline-${link.id}'),
                    size: AppButtonSize.small,
                    onPressed: busy ? null : onDecline,
                  ),
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: FilledButton.tonal(
                    key: Key('partner-accept-${link.id}'),
                    onPressed: busy ? null : onAccept,
                    child: Text(l.s0811_acceptInvite),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActivePhotographerCard extends StatelessWidget {
  const _ActivePhotographerCard({required this.link, required this.onEnd});

  final PartnerLink link;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final name = link.photographerName ?? link.photographerId;
    return GlassCard(
      key: Key('partner-active-${link.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s2,
        ),
        child: Row(
          children: [
            AppAvatar(
              name: name,
              url: link.photographerAvatarUrl,
              size: AppAvatarSize.sm,
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              key: Key('partner-end-${link.id}'),
              onPressed: onEnd,
              style: TextButton.styleFrom(foregroundColor: scheme.error),
              child: Text(l.s0811_endLink),
            ),
          ],
        ),
      ),
    );
  }
}
