// lib/features/spot_walks/walk_collect_chip.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';

/// "Đang góp đường đi" on S29.07, S13.09 and S14.03: there only while a walk
/// is being kept. A tap goes to the switch that ends it (S22.03-map).
class WalkCollectChip extends ConsumerWidget {
  const WalkCollectChip({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(walkCollectorProvider)) return const SizedBox.shrink();
    final l = context.l10n;
    return AppChip(
      key: const Key('walk-collect'),
      label: l.walkCollecting,
      semanticsLabel: l.walkCollectingA11y,
      selected: true,
      leading: const AppIcon(AppIcons.directionsWalk, size: 14),
      onChanged: (_) => unawaited(context.push('/settings/privacy')),
    );
  }
}
