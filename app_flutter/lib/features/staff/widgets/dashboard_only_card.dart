// lib/features/staff/widgets/dashboard_only_card.dart
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';

/// "Làm trên dashboard": names the work that is not in the app. Text only,
/// so nothing here looks like it could be tapped.
class DashboardOnlyCard extends StatelessWidget {
  const DashboardOnlyCard({super.key, required this.body});

  /// Which work, and why it needs the big screen.
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return MergeSemantics(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s3),
          child: Row(
            children: [
              AppIcon(AppIcons.computer, color: muted),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.s23_dashboardOnly,
                      style: theme.textTheme.titleSmall,
                    ),
                    Text(
                      body,
                      style: theme.textTheme.bodySmall?.copyWith(color: muted),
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
