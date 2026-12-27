// lib/features/viewpoints/nav/directions_sheet.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/viewpoints/viewpoint_paths.dart';

/// Whether S29.07 can guide this user: not while the slice is off, and not a
/// collector, whose map is the internal one.
bool canNavigateInApp(WidgetRef ref) =>
    ref.read(viewpointsEnabledProvider) &&
    ref.read(staffAccessProvider).value?.isCollector != true;

/// "Chỉ đường" to [at]: S29.02-directions, or straight to Google Maps when the
/// app cannot guide this user. [onInApp] runs once the sheet has closed.
Future<void> openDirectionsTo(
  BuildContext context,
  WidgetRef ref, {
  required String name,
  required MapPoint at,
  required VoidCallback onInApp,
}) async {
  // Not through [ref] later: a sheet that calls this may be gone by then.
  final launcher = ref.read(externalLauncherProvider);
  if (canNavigateInApp(ref)) {
    final inApp = await showAppSheet<bool>(
      context,
      builder: (_) => DirectionsSheet(name: name),
    );
    if (inApp == null) return;
    if (inApp) return onInApp();
  }
  await launcher.open(deviceMapsUri(at));
}

/// S29.02-directions: two equal ways to get there, so neither is the primary
/// button. Pops true for the app's own guiding, false for Google Maps.
class DirectionsSheet extends StatelessWidget {
  const DirectionsSheet({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    void pick(bool inApp) => Navigator.of(context).pop(inApp);
    return SingleChildScrollView(
      key: const Key('directions-sheet'),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        0,
        AppSpace.s4,
        AppSpace.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(
              l.s2902_dirTitle(name),
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: AppSpace.s3),
          _Way(
            key: const Key('directions-in-app'),
            icon: AppIcons.nearMe,
            title: l.s2902_dirInApp,
            hint: l.s2902_dirInAppHint,
            onTap: () => pick(true),
          ),
          const SizedBox(height: AppSpace.s2),
          _Way(
            key: const Key('directions-maps'),
            icon: AppIcons.map,
            title: l.s2902_dirMaps,
            hint: l.s2902_dirMapsHint,
            onTap: () => pick(false),
          ),
        ],
      ),
    );
  }
}

class _Way extends StatelessWidget {
  const _Way({
    super.key,
    required this.icon,
    required this.title,
    required this.hint,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(AppRadius.lg);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: Material(
          color: theme.colorScheme.surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(color: theme.colorScheme.outline),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s3),
              child: Row(
                children: [
                  AppIcon(icon, size: 22, color: context.mutedForeground),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          hint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AppIcon(
                    AppIcons.chevron,
                    size: 18,
                    color: context.mutedForeground,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
