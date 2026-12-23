// lib/features/ads/unlock_more.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/ads/ads_providers.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/features/ads/sponsor_card.dart';

/// The tile after the free photographers on S02.06/S02.07 (#431): one ad
/// unlocks the next [batchSize]. An outline button, never the screen's
/// primary action.
class UnlockMoreTile extends ConsumerStatefulWidget {
  const UnlockMoreTile({
    super.key,
    required this.batchSize,
    required this.onUnlocked,
    this.geohash5,
  });

  final int batchSize;

  /// Called when the ad finished (or there was none to show).
  final VoidCallback onUnlocked;

  /// The searched area, for sponsors that target an area.
  final String? geohash5;

  @override
  ConsumerState<UnlockMoreTile> createState() => _UnlockMoreTileState();
}

class _UnlockMoreTileState extends ConsumerState<UnlockMoreTile> {
  bool _busy = false;

  Future<void> _unlock() async {
    setState(() => _busy = true);
    final ok = await showUnlockAd(context, ref, geohash5: widget.geohash5);
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) widget.onUnlocked();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return GlassCard(
      key: const Key('unlock-more'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.adUnlockTitle(widget.batchSize),
              style: TextStyle(
                fontSize: AppText.base,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: AppSpace.s1),
            Text(
              l.adUnlockHint,
              style: TextStyle(
                fontSize: AppText.sm,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            AppButton.outline(
              l.adUnlockAction,
              size: AppButtonSize.small,
              // Disabled, not spinning, while the ad shows: no frame loop
              // under the sheet (#79).
              onPressed: _busy ? null : _unlock,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows one ad to unlock more photographers (#431) and says whether to
/// unlock: an internal sponsor sheet with a static "Tiếp tục" (true when it
/// or the sponsor's CTA is tapped, false when dismissed), else an AdMob
/// rewarded ad when the policy allows it, else nothing. No-fill never blocks
/// the user: with no sponsor and no rewarded ad (or a failed one) it unlocks
/// for free. With the unlock gate off it unlocks without asking.
Future<bool> showUnlockAd(
  BuildContext context,
  WidgetRef ref, {
  String? geohash5,
}) async {
  final policy = ref.read(adsPolicyProvider);
  if (!policy.unlockOn) return true;
  final repo = ref.read(sponsoredAdRepositoryProvider);
  final ad = await repo.pick(SponsoredSlot.unlock, geohash5: geohash5);
  if (ad != null) {
    if (!context.mounted) return true;
    final open = await showAppSheet<_SheetChoice>(
      context,
      builder: (_) => _UnlockSheet(ad: ad),
    );
    switch (open) {
      case _SheetChoice.continued:
        await repo.record(ad.id, SponsoredEvent.completion);
        return true;
      case _SheetChoice.cta:
        await repo.record(ad.id, SponsoredEvent.click);
        if (context.mounted) await openSponsorTarget(context, ref, ad.target);
        return true;
      case null:
        return false;
    }
  }
  final unit = policy.admob.rewardedFor(defaultTargetPlatform);
  if (policy.unlock.admobFallback && unit != null) {
    // Earned or not (no-fill, error, closed early), the batch unlocks.
    await ref.read(adNetworkProvider).showRewarded(unit);
  }
  return true;
}

enum _SheetChoice { continued, cta }

/// The static sponsor sheet: no countdown, "Tiếp tục" works at once.
class _UnlockSheet extends ConsumerStatefulWidget {
  const _UnlockSheet({required this.ad});

  final SponsoredAd ad;

  @override
  ConsumerState<_UnlockSheet> createState() => _UnlockSheetState();
}

class _UnlockSheetState extends ConsumerState<_UnlockSheet> {
  @override
  void initState() {
    super.initState();
    ref
        .read(sponsoredAdRepositoryProvider)
        .record(widget.ad.id, SponsoredEvent.impression);
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s2,
        AppSpace.s4,
        AppSpace.s4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SponsorCard(
            ad: widget.ad,
            onOpen: () => Navigator.of(context).pop(_SheetChoice.cta),
          ),
          const SizedBox(height: AppSpace.s3),
          AppButton.text(
            context.l10n.adContinue,
            key: const Key('unlock-continue'),
            onPressed: () => Navigator.of(context).pop(_SheetChoice.continued),
          ),
        ],
      ),
    ),
  );
}
