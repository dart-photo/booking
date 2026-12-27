// lib/features/spot_walks/walk_needed_card.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/features/spots/spot_format.dart';

/// S29.02-walk, under the mini map: says what the map of [spot] still lacks
/// and opens S29.07. Takes no room when nothing is missing or while recording
/// is off.
class WalkNeededCard extends ConsumerWidget {
  const WalkNeededCard({super.key, required this.spot});

  final Spot spot;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!spot.walkNeeded || !ref.watch(spotWalksEnabledProvider)) {
      return const SizedBox.shrink();
    }
    final l = context.l10n;
    final title = switch ((spot.hasBorder, spot.hasPath)) {
      (false, false) => l.s2902_walkNoBoth,
      (false, true) => l.s2902_walkNoBorder,
      (true, false) => l.s2902_walkNoPath,
      (true, true) => null,
    };
    if (title == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      key: const Key('walk-needed'),
      padding: const EdgeInsets.only(top: AppSpace.s3),
      child: GlassCard(
        highlight: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(AppIcons.directionsWalk, color: muted),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s1),
                    Text(
                      l.s2902_walkBody,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
                    ),
                    const SizedBox(height: AppSpace.s2),
                    AppButton.outline(
                      l.s2902_walkOpen,
                      key: const Key('walk-needed-open'),
                      size: AppButtonSize.small,
                      onPressed: () => unawaited(
                        context.push(viewpointMapLink(spot.id, nav: true)),
                      ),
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
