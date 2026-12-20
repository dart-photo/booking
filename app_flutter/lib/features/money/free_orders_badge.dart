// lib/features/money/free_orders_badge.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/money/money_providers.dart';

/// "Còn N đơn miễn phí" (be#67) on S04.03, next to the money summary. Reads
/// `getMyNormalisation`; shows nothing while loading, on error, when signed
/// out or when no free order is left.
class FreeOrdersBadge extends ConsumerWidget {
  const FreeOrdersBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = ref.watch(myNormalisationProvider).value?.freeOrdersLeft ?? 0;
    if (left <= 0) return const SizedBox.shrink();
    final dark = Theme.of(context).brightness == Brightness.dark;
    final fill = dark ? AppColorsDark.freeBg : AppColors.freeBg;
    final ink = dark ? AppColorsDark.freeInk : AppColors.freeInk;
    return Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        key: const Key('free-orders-badge'),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadius.full),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s2,
            vertical: 3,
          ),
          child: Text(
            context.l10n.freeOrdersLeft(left),
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: AppText.xs,
              fontWeight: FontWeight.w600,
              color: ink,
            ),
          ),
        ),
      ),
    );
  }
}
