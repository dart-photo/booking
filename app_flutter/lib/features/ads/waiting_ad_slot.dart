// lib/features/ads/waiting_ad_slot.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/ads/ads_providers.dart';
import 'package:photobooking/data/ads/sponsored_ad.dart';
import 'package:photobooking/features/ads/sponsor_card.dart';

/// Waiting-slot ids whose sponsor impression was already counted this
/// session, so a rebuild or coming back to the screen counts nothing more.
final waitingImpressionsProvider = Provider<Set<String>>((_) => <String>{});

/// The one ad slot while a customer waits after ordering (#431: S05.02 while
/// `requested`, S13.03). An internal sponsor first, else an AdMob banner when
/// the policy allows it, else nothing. It renders nothing while it picks (no
/// loader flashing on a waiting screen) and never animates.
///
/// [contextId] names what the customer waits for (`booking:<id>`,
/// `instant:<id>`); the sponsor impression is counted once per id.
class WaitingAdSlot extends ConsumerStatefulWidget {
  const WaitingAdSlot({super.key, required this.contextId, this.geohash5});

  final String contextId;

  /// Area of the order, for sponsors that target an area.
  final String? geohash5;

  @override
  ConsumerState<WaitingAdSlot> createState() => _WaitingAdSlotState();
}

class _WaitingAdSlotState extends ConsumerState<WaitingAdSlot> {
  SponsoredAd? _ad;

  /// The AdMob banner, built once so a rebuild never reloads it.
  Widget? _banner;
  bool _bannerFailed = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(adsPolicyProvider).waitingOn) _pick();
  }

  Future<void> _pick() async {
    final ad = await ref
        .read(sponsoredAdRepositoryProvider)
        .pick(SponsoredSlot.waiting, geohash5: widget.geohash5);
    if (!mounted) return;
    if (ad != null) {
      setState(() => _ad = ad);
      final seen = ref.read(waitingImpressionsProvider);
      if (seen.add(widget.contextId)) {
        await ref
            .read(sponsoredAdRepositoryProvider)
            .record(ad.id, SponsoredEvent.impression);
      }
      return;
    }
    final policy = ref.read(adsPolicyProvider);
    final unit = policy.admob.bannerFor(defaultTargetPlatform);
    if (!policy.waiting.admobFallback || unit == null) return;
    final banner = ref
        .read(adNetworkProvider)
        .banner(unit, onFailed: _onBannerFailed);
    if (banner != null) setState(() => _banner = banner);
  }

  void _onBannerFailed() {
    if (mounted) setState(() => _bannerFailed = true);
  }

  Future<void> _open(SponsoredAd ad) async {
    await ref
        .read(sponsoredAdRepositoryProvider)
        .record(ad.id, SponsoredEvent.click);
    if (!mounted) return;
    await openSponsorTarget(context, ref, ad.target);
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (ad != null) {
      return _padded(SponsorCard(ad: ad, onOpen: () => _open(ad)));
    }
    final banner = _banner;
    if (banner == null || _bannerFailed) return const SizedBox.shrink();
    return _padded(
      GlassCard(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AdLabel(context.l10n.adLabel),
              const SizedBox(height: AppSpace.s2),
              Center(child: banner),
            ],
          ),
        ),
      ),
    );
  }

  Widget _padded(Widget child) => Padding(
    key: const Key('waiting-ad-slot'),
    padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
    child: child,
  );
}
