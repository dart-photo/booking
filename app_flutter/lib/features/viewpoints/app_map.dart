// lib/features/viewpoints/app_map.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/map_providers.dart';

/// Which attribution line an [AppMap] draws: the base map, with the tile
/// host, or with the elevation tiles of the hillshade too.
enum MapCredit { short, base, terrain }

/// The scene map of the viewpoints screens: the engine's map and, always, its
/// attribution line (tap it for the full credits).
class AppMap extends ConsumerWidget {
  const AppMap({
    super.key,
    required this.scene,
    required this.initial,
    required this.credit,
    this.interactive = true,
    this.attributionBottom = AppSpace.s1,
    this.fullCredit,
    this.controller,
    this.onTap,
    this.onCameraIdle,
    this.onUserMove,
    this.onMapError,
  });

  final MapScene scene;
  final GeoBounds initial;
  final MapCredit credit;
  final bool interactive;

  /// Distance of the attribution line from the bottom edge (clear of a sheet).
  final double attributionBottom;

  /// Extra credit text shown under the full credits (e.g. the elevation
  /// source the API names).
  final String? fullCredit;
  final MapEngineController? controller;
  final ValueChanged<MapTap>? onTap;
  final ValueChanged<MapViewport>? onCameraIdle;
  final VoidCallback? onUserMove;
  final VoidCallback? onMapError;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final engine = ref.watch(mapEngineProvider);
    final has3d = ref.watch(mapConfigProvider).buildingsUrl.isNotEmpty;
    final text = switch (credit) {
      MapCredit.short => l.mapCreditShort,
      MapCredit.base => l.mapCreditBase,
      MapCredit.terrain => l.mapCreditTerrain,
    };
    return Stack(
      children: [
        Positioned.fill(
          child: engine.scene(
            scene: scene,
            initial: initial,
            interactive: interactive,
            controller: controller,
            onTap: onTap,
            onCameraIdle: onCameraIdle,
            onUserMove: onUserMove,
            onMapError: onMapError,
          ),
        ),
        Positioned(
          left: AppSpace.s2,
          bottom: attributionBottom,
          child: GestureDetector(
            key: const Key('map-attribution'),
            behavior: HitTestBehavior.opaque,
            onTap: () => showAppSheet<void>(
              context,
              builder: (_) => Padding(
                padding: const EdgeInsets.all(AppSpace.s4),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l.mapCreditFull),
                    if (has3d) ...[
                      const SizedBox(height: AppSpace.s2),
                      Text(l.mapCreditBuildings),
                    ],
                    if (fullCredit != null) ...[
                      const SizedBox(height: AppSpace.s2),
                      Text(fullCredit!),
                    ],
                  ],
                ),
              ),
            ),
            // On its own ground: the map under it is light in both themes.
            child: ColoredBox(
              color: Theme.of(context).colorScheme.surface
                  .withValues(alpha: 0.8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1),
                child: Text(
                  text,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A round button on top of a map (mock `.vside .ic`).
class MapRoundButton extends StatelessWidget {
  const MapRoundButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.selected = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: CircleBorder(side: BorderSide(color: theme.colorScheme.outline)),
      child: IconButton(
        tooltip: tooltip,
        isSelected: selected,
        icon: AppIcon(icon),
        onPressed: onPressed,
      ),
    );
  }
}
