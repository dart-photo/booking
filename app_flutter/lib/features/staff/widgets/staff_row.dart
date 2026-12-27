// lib/features/staff/widgets/staff_row.dart
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';

/// One item of a staff queue (mock `.nrow`): who, what, and how long it has
/// waited. Without [onTap] it is plain text, for the eye and for a screen
/// reader.
class StaffRow extends StatelessWidget {
  const StaffRow({
    super.key,
    required this.icon,
    this.alert = false,
    required this.title,
    required this.lines,
    this.trailing,
    this.onTap,
  });

  final IconData icon;

  /// Colours the icon; [lines] or [trailing] must say why.
  final bool alert;
  final String title;
  final List<String> lines;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Large text leaves no room at the side.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSpace.s12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s3),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.surfaceContainerHighest,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.s2),
                child: AppIcon(
                  icon,
                  size: AppIconSize.sm,
                  color: alert ? scheme.error : scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.textTheme.titleSmall),
                  for (final line in lines)
                    Text(line, style: theme.textTheme.bodySmall),
                  if (stacked) ?trailing,
                ],
              ),
            ),
            if (!stacked && trailing != null) ...[
              const SizedBox(width: AppSpace.s2),
              trailing!,
            ],
          ],
        ),
      ),
    );
    return MergeSemantics(
      child: onTap == null
          ? row
          : Semantics(
              button: true,
              child: InkWell(onTap: onTap, child: row),
            ),
    );
  }
}
