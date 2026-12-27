// lib/features/staff/disputes/staff_dispute_badges.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/staff_dispute.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_text.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';

/// Where a dispute stands: how long it waits, a red box once it is overdue,
/// and who has not answered.
class StaffDisputeBadges extends ConsumerWidget {
  const StaffDisputeBadges(this.dispute, {super.key});

  final StaffDispute dispute;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final d = dispute;
    final resolvedAt = d.resolvedAt;
    return Wrap(
      spacing: AppSpace.s2,
      runSpacing: AppSpace.s1,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!d.open)
          _Tag(
            resolvedAt == null
                ? l.s2301_tabResolved
                : l.s2301_resolvedAt(
                    staffMessageTime(resolvedAt, ref.watch(clockProvider)()),
                  ),
          )
        else if (d.overdue)
          OverdueBox(l.s2301_overdue(d.ageHours))
        else
          _Tag(l.s2301_waiting(d.ageHours)),
        if (d.awaitingStaff) _Tag(l.s2301_awaitingStaff),
        if (d.providerSilent) _Tag(l.s2301_providerSilent),
      ],
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary,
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
            color: theme.colorScheme.onSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
