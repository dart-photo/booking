// lib/features/ads/sponsor_card.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/data/contact/contact_providers.dart';

/// The label row of an ad card: "Được tài trợ" or "Quảng cáo" (#431).
class AdLabel extends StatelessWidget {
  const AdLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        AppIcon(AppIcons.campaign, size: 14, color: scheme.onSurfaceVariant),
        const SizedBox(width: AppSpace.s1),
        Text(
          text,
          style: TextStyle(
            fontSize: AppText.xs2,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// A static internal sponsor card (#431): label, 56×56 image, sponsor,
/// title, body and a text CTA. No animation, so a waiting screen stays idle.
class SponsorCard extends StatelessWidget {
  const SponsorCard({super.key, required this.ad, required this.onOpen});

  final SponsoredAd ad;

  /// Tapping the card or its CTA.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final body = ad.body;
    return GlassCard(
      child: InkWell(
        key: Key('sponsor-${ad.id}'),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s3,
            AppSpace.s4,
            AppSpace.s1,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdLabel(context.l10n.adSponsored),
              const SizedBox(height: AppSpace.s2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: NetworkPhoto(
                        url: ad.imageUrl,
                        semanticLabel: ad.sponsorName,
                        retry: false,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ad.sponsorName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppText.sm,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Text(
                          ad.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppText.base,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        if (body != null)
                          Text(
                            body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppText.sm,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: AppButton.text(
                  ad.ctaLabel,
                  size: AppButtonSize.small,
                  onPressed: onOpen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens what a sponsor card points at: a profile in the app, or an https
/// page outside it. Returns once the navigation has started.
Future<void> openSponsorTarget(
  BuildContext context,
  WidgetRef ref,
  SponsoredTarget target,
) async {
  switch (target.kind) {
    case SponsoredTargetKind.profile:
      // Not awaited: push completes only when the profile is closed.
      unawaited(context.push('/u/${target.userId}'));
    case SponsoredTargetKind.url:
      await ref.read(externalLauncherProvider).open(target.url!);
  }
}
