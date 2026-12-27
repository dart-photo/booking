// lib/features/viewpoints/viewpoint_list_sheet.dart
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_scene.dart';

/// Fraction of the screen the collapsed sheet takes; the map keeps its
/// attribution line above it.
const double vpSheetCollapsed = 0.32;

/// S29.07 bottom sheet: count and elevation range (or the floor and the
/// building count), the three sort chips and the list, draggable to full
/// height. [rows] is null while the data loads (skeleton rows).
class ViewpointListSheet extends StatelessWidget {
  const ViewpointListSheet({
    super.key,
    required this.data,
    required this.filter,
    required this.rows,
    required this.sort,
    required this.onSort,
    required this.onOpen,
    this.empty,
  });

  final SpotViewpoints data;
  final MapFilter filter;
  final List<PublicViewpoint>? rows;
  final VpSort sort;
  final ValueChanged<VpSort> onSort;
  final ValueChanged<PublicViewpoint> onOpen;

  /// Shown for a spot without viewpoints instead of the line saying so.
  final Widget? empty;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final rows = this.rows ?? const <PublicViewpoint>[];
    return DraggableScrollableSheet(
      initialChildSize: vpSheetCollapsed,
      minChildSize: 0.2,
      maxChildSize: 0.9,
      snap: true,
      snapSizes: const [vpSheetCollapsed],
      // A Material, not a DecoratedBox, so the rows' ink splashes show.
      builder: (context, controller) => Material(
        key: const Key('vp-list-sheet'),
        color: theme.colorScheme.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        child: ListView(
          controller: controller,
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s2,
            AppSpace.s4,
            AppSpace.s6,
          ),
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outline,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s2),
            // A spot known only by its border or paths (be#175).
            if (data.viewpoints.isEmpty)
              empty ??
                  Text(
                    context.l10n.s2907_empty,
                    key: const Key('vp-list-empty'),
                    style: theme.textTheme.bodyMedium,
                  )
            else ...[
              _Header(data: data, filter: filter, shown: rows),
              const SizedBox(height: AppSpace.s2),
              _SortChips(sort: sort, onSort: onSort),
              const SizedBox(height: AppSpace.s2),
            ],
            for (final v in rows)
              _Row(data: data, vp: v, onTap: () => onOpen(v)),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.data,
    required this.filter,
    required this.shown,
  });

  final SpotViewpoints data;
  final MapFilter filter;
  final List<PublicViewpoint> shown;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final floor = selectedFloor(data, filter);
    final String title;
    final String? meta;
    if (floor != null) {
      title = l.s2907_floorCount(floor.name, shown.length);
      meta = l.s2907_buildingCount(data.viewpoints.length);
    } else {
      title = l.s2907_sheetCount(shown.length);
      final r = elevationRange(shown);
      meta = r == null
          ? null
          : l.s2907_range(
              formatMeters(r.min).replaceFirst(' m', ''),
              formatMeters(r.max).replaceFirst(' m', ''),
            );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        if (meta != null)
          Text(
            meta,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.mutedForeground,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}

class _SortChips extends StatelessWidget {
  const _SortChips({required this.sort, required this.onSort});

  final VpSort sort;
  final ValueChanged<VpSort> onSort;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final labels = {
      VpSort.highest: l.s2907_sortHighest,
      VpSort.nearMe: l.s2907_sortNear,
      VpSort.bestNow: l.s2907_sortNow,
    };
    return Wrap(
      spacing: AppSpace.s2,
      runSpacing: AppSpace.s1,
      children: [
        for (final e in labels.entries)
          AppChip(
            label: e.value,
            selected: sort == e.key,
            onChanged: (_) => onSort(e.key),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.data, required this.vp, required this.onTap});

  final SpotViewpoints data;
  final PublicViewpoint vp;
  final VoidCallback onTap;

  String _line(BuildContext context) {
    final l = context.l10n;
    final floored = data.layout.floors.isNotEmpty;
    String? lead;
    for (final z in data.layout.zones) {
      if (z.id == vp.zoneId) lead = z.name;
    }
    lead ??= vp.accessNote;
    if (lead == null && floored) {
      final code = vp.floorCode;
      lead = code == null
          ? l.s2907_noFloor
          : data.layout.floors
                    .where((f) => f.code == code)
                    .map((f) => f.name)
                    .firstOrNull ??
                code;
    }
    final time = vp.bestTimes.isEmpty
        ? null
        : bestTimeLabel(l, vp.bestTimes.first);
    return [?lead, ?time].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final floored = data.layout.floors.isNotEmpty;
    final trailing =
        vp.floorCode ??
        (vp.elevationM == null ? null : formatMeters(vp.elevationM!));
    final line = _line(context);
    return InkWell(
      key: Key('vp-row-${vp.id}'),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
        child: Row(
          children: [
            if (floored)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.md),
                child: SizedBox.square(
                  dimension: 44,
                  child: vp.photos.isEmpty
                      ? ColoredBox(
                          color: theme.colorScheme.surfaceContainerHighest,
                        )
                      : NetworkPhoto(url: vp.photos.first.thumbUrl),
                ),
              )
            else
              DecoratedBox(
                decoration: BoxDecoration(
                  color: zoneColor(data, vp.zoneId),
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 10),
              ),
            const SizedBox(width: AppSpace.s3),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vp.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (line.isNotEmpty)
                    Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: context.mutedForeground,
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null)
              Text(
                trailing,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Rows shaped like [_Row] while the viewpoints load.
class ViewpointRowsSkeleton extends StatelessWidget {
  const ViewpointRowsSkeleton({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < 3; i++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
          child: Row(
            children: [
              AppSkeleton.circle(size: 10),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppSkeleton.box(width: 140, height: 14),
                    const SizedBox(height: AppSpace.s1),
                    AppSkeleton.box(width: 90, height: 12),
                  ],
                ),
              ),
              AppSkeleton.box(width: 50, height: 14),
            ],
          ),
        ),
    ],
  );
}
