// lib/features/staff/widgets/overdue_label.dart
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// How long something has waited: "40 phút", "8 giờ", "2 ngày".
String staffWaitText(AppLocalizations l, Duration waited) =>
    switch (waited.inHours) {
      // A phone clock behind the server's would give less than nothing.
      < 1 => l.s23_waitMinutes(math.max(1, waited.inMinutes)),
      final hours && < 48 => l.s23_waitHours(hours),
      _ => l.s23_waitDays(waited.inDays),
    };

/// Red box for overdue work; [text] must say so by itself.
class OverdueBox extends StatelessWidget {
  const OverdueBox(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.error,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s2,
          vertical: AppSpace.s1,
        ),
        child: Text(
          text,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onError,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// How long an item has waited: plain text while it is on time ("40 phút",
/// "8 giờ", "2 ngày"), a red "Chờ 14 giờ" once it is overdue. Overdue is
/// always said in words and hours, never by the colour alone.
class OverdueLabel extends ConsumerWidget {
  const OverdueLabel({super.key, required this.since, required this.lateAfter});

  /// The server's instant (UTC).
  final DateTime since;

  /// Null for an item that has no target, so is never overdue.
  final Duration? lateAfter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final waited = ref.watch(clockProvider)().difference(since);
    final hours = waited.inHours;
    if (lateAfter case final limit? when waited > limit) {
      return Semantics(
        label: l.s23_overdueA11y(hours),
        excludeSemantics: true,
        child: OverdueBox(l.s23_overdue(hours)),
      );
    }
    return Text(
      staffWaitText(l, waited),
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}
