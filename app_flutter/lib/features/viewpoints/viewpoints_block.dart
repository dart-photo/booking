// lib/features/viewpoints/viewpoints_block.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/spots/spot_format.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';
import 'package:photobooking/features/viewpoints/internal/internal_entry.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';

/// S29.02 block "Chỗ đứng chụp đẹp": a real mini map with a pin per approved
/// viewpoint, the spot's borders and walking paths (be#175), and a row of
/// cards. A spot with a border or a path but no approved viewpoint shows the
/// map as "Bản đồ địa điểm" above [fallback]. Shows only [fallback] (today's
/// name and "Chỉ đường" row) while the slice is off, while nothing has loaded,
/// on an error and when the spot has neither.
class ViewpointsBlock extends ConsumerWidget {
  const ViewpointsBlock({
    super.key,
    required this.spot,
    required this.fallback,
    this.addAction,
  });

  final Spot spot;
  final Widget fallback;

  /// Shown next to the count; defaults to the collector's "+ Thêm"
  /// ([InternalAddButton], which hides itself for everyone else).
  final Widget? addAction;

  static const double mapHeight = 132;
  static const double cardWidth = 124;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(viewpointsEnabledProvider)) return fallback;
    final data = ref.watch(spotViewpointsProvider(spot.id)).value;
    final l = context.l10n;
    final theme = Theme.of(context);
    final add = addAction ?? InternalAddButton(spotId: spot.id);
    if (data == null || (data.viewpoints.isEmpty && !data.hasShape)) {
      // A collector can add the first viewpoint from here: the title row
      // with "+ Thêm" stays above today's static row.
      final collector =
          ref.watch(staffAccessProvider).value?.isCollector == true;
      if (!collector) return fallback;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.s2902_vpTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              add,
            ],
          ),
          const SizedBox(height: AppSpace.s2),
          fallback,
        ],
      );
    }
    final hasViewpoints = data.viewpoints.isNotEmpty;
    final ordered = orderViewpoints(data.viewpoints, data.layout.floors);
    void openMap([String? vp]) =>
        context.push(viewpointMapLink(spot.id, vp: vp));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                hasViewpoints ? l.s2902_vpTitle : l.s2902_shapeTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            add,
            if (hasViewpoints)
              GestureDetector(
                key: const Key('vp-count'),
                behavior: HitTestBehavior.opaque,
                onTap: openMap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s2,
                    vertical: AppSpace.s1,
                  ),
                  child: Text(
                    l.s2902_vpCount(data.viewpoints.length),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s2),
        _MiniMap(data: data, onOpen: openMap),
        const SizedBox(height: AppSpace.s2),
        // Without cards the "Chỉ đường" row stays under the map.
        if (!hasViewpoints)
          fallback
        else
          SizedBox(
            height: cardWidth * 5 / 4,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: ordered.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpace.s2),
              itemBuilder: (_, i) => _VpCard(
                vp: ordered[i],
                data: data,
                onTap: () => openMap(ordered[i].id),
              ),
            ),
          ),
      ],
    );
  }
}

class _MiniMap extends StatelessWidget {
  const _MiniMap({required this.data, required this.onOpen});

  final SpotViewpoints data;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final color = Theme.of(context).colorScheme.primary;
    final scene = MapScene(
      areas: borderAreas(data.layout.spotId, data.borders, color),
      lines: pathLines(data.layout.paths, color),
      pins: [
        for (final v in data.viewpoints)
          ScenePin(
            id: v.id,
            at: v.point,
            label: '',
            color: zoneColor(data, v.zoneId),
          ),
      ],
      hillshade: false,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: SizedBox(
        height: ViewpointsBlock.mapHeight,
        child: Stack(
          children: [
            Positioned.fill(
              child: AppMap(
                scene: scene,
                // Not null: the block shows only with something to draw.
                initial: shapeBounds(data)!,
                credit: MapCredit.short,
                interactive: false,
              ),
            ),
            // Opens S29.07; leaves the attribution line at the bottom
            // reachable.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: AppSpace.s6,
              child: Semantics(
                button: true,
                label: data.viewpoints.isEmpty
                    ? l.s2902_shapeMapLabel
                    : l.s2902_vpMapLabel,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onOpen,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            Positioned(
              right: AppSpace.s2,
              bottom: AppSpace.s2,
              child: AppButton.outline(
                l.s2902_vpOpenMap,
                size: AppButtonSize.xsmall,
                onPressed: onOpen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VpCard extends StatelessWidget {
  const _VpCard({required this.vp, required this.data, required this.onTap});

  final PublicViewpoint vp;
  final SpotViewpoints data;
  final VoidCallback onTap;

  String _line(BuildContext context) {
    final l = context.l10n;
    final time = vp.bestTimes.isEmpty
        ? null
        : bestTimeLabel(l, vp.bestTimes.first);
    String? lead;
    final code = vp.floorCode;
    if (code != null) {
      lead =
          data.layout.floors
              .where((f) => f.code == code)
              .map((f) => f.name)
              .firstOrNull ??
          code;
    } else if (vp.elevationM != null) {
      lead = formatMeters(vp.elevationM!);
    }
    if (lead == null) return time ?? '';
    if (time == null) return lead;
    return code != null
        ? l.s2902_vpCardFloor(lead, time)
        : l.s2902_vpCardOutdoor(lead, time);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final line = _line(context);
    return GestureDetector(
      key: Key('vp-card-${vp.id}'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: SizedBox(
          width: ViewpointsBlock.cardWidth,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: theme.colorScheme.surfaceContainerHighest),
              if (vp.photos.isNotEmpty)
                NetworkPhoto(url: vp.photos.first.thumbUrl),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.center,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), AppColors.scrim],
                  ),
                ),
              ),
              Positioned(
                left: AppSpace.s2,
                right: AppSpace.s2,
                bottom: AppSpace.s2,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vp.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: AppColors.onScrim,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (line.isNotEmpty)
                      Text(
                        line,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppColors.onScrim,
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
