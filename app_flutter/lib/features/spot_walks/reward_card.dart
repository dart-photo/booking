// lib/features/spot_walks/reward_card.dart
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';

/// The fee rewards waiting for an order, at the top of S29.16. Takes no room
/// without one. While the platform takes no fee it says when they can be used
/// (S29.16-feeoff).
class RewardCard extends StatelessWidget {
  const RewardCard({super.key, required this.rewards});

  /// Null while unknown.
  final MyFeeRewards? rewards;

  @override
  Widget build(BuildContext context) {
    final r = rewards;
    if (r == null || !r.enabled || r.available <= 0) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final ink = dark ? AppColorsDark.freeInk : AppColors.freeInk;
    return Padding(
      key: const Key('walk-rewards'),
      padding: const EdgeInsets.only(bottom: AppSpace.s3),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? AppColorsDark.freeBg : AppColors.freeBg,
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s3),
          child: Row(
            children: [
              AppIcon(AppIcons.ticket, color: ink),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.s2916_rewardTitle(r.available),
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      r.active ? l.s2916_rewardBody : l.s2916_rewardFeeOff,
                      style: theme.textTheme.bodySmall?.copyWith(color: ink),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
