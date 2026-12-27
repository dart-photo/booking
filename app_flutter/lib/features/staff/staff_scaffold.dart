// lib/features/staff/staff_scaffold.dart
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';

/// The frame of every S23 screen in the app: back, title and the "Nội bộ"
/// mark (mock `.vint`).
class StaffScaffold extends StatelessWidget {
  const StaffScaffold({super.key, required this.title, required this.body});

  final String title;
  final Widget body;

  void _back(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppTab.profile.path);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s2,
                vertical: AppSpace.s1,
              ),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('staff-back'),
                    tooltip: l.s2909_back,
                    onPressed: () => _back(context),
                    icon: const AppIcon(AppIcons.back),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(title, style: theme.textTheme.titleMedium),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpace.s3,
                        vertical: AppSpace.s1,
                      ),
                      child: Text(
                        l.s2907_internal,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s2),
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}

/// Stands in for a queue or item screen until its own task builds it.
class StaffPlaceholderScreen extends StatelessWidget {
  const StaffPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StaffScaffold(
      title: l.s2309_title,
      body: EmptyState(title: l.s2309_soonTitle, body: l.s2309_soonBody),
    );
  }
}
