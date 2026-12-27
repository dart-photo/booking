// lib/features/viewpoints/viewpoint_route_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/spots/spot_format.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';
import 'package:photobooking/features/viewpoints/elevation_profile_chart.dart';
import 'package:photobooking/features/viewpoints/nav/directions_sheet.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/features/viewpoints/viewpoint_paths.dart';
import 'package:photobooking/features/viewpoints/viewpoint_sheet.dart';
import 'package:photobooking/data/map/geo.dart';

/// S29.08-route: the walking path to a viewpoint with its length, climb,
/// walking time and elevation profile.
class ViewpointRouteScreen extends ConsumerWidget {
  const ViewpointRouteScreen({
    super.key,
    required this.spotId,
    required this.viewpointId,
  });

  final String spotId;
  final String viewpointId;

  static const double mapHeight = 200;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final async = ref.watch(spotViewpointsProvider(spotId));
    return ScreenCode(
      ScreenCodes.viewpointDetail,
      label: 'route',
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('vp-route-back'),
            tooltip: l.back,
            icon: const AppIcon(AppIcons.back),
            onPressed: () => context.canPop()
                ? context.pop()
                : context.go(viewpointMapLink(spotId, vp: viewpointId)),
          ),
          title: Text(l.s2908_routeTitle),
        ),
        body: AsyncView<SpotViewpoints?>(
          value: async,
          onRetry: () => ref.invalidate(spotViewpointsProvider(spotId)),
          isEmpty: (d) =>
              d == null ||
              d.viewpoints.every((v) => v.id != viewpointId) ||
              pathTo(
                    d.viewpoints.firstWhere((v) => v.id == viewpointId),
                    d.layout.paths,
                  ) ==
                  null,
          empty: (_) => Center(child: Text(l.s2908_noPath)),
          data: (context, data) {
            final v = data!.viewpoints.firstWhere((v) => v.id == viewpointId);
            return _RouteBody(
              data: data,
              viewpoint: v,
              path: pathTo(v, data.layout.paths)!,
            );
          },
        ),
      ),
    );
  }
}

class _RouteBody extends ConsumerWidget {
  const _RouteBody({
    required this.data,
    required this.viewpoint,
    required this.path,
  });

  final SpotViewpoints data;
  final PublicViewpoint viewpoint;
  final SpotPath path;

  /// Back to the map this was opened from, which then guides there; a new map
  /// in place of this screen when it was opened by a link.
  void _navigate(BuildContext context) {
    if (!context.mounted) return;
    if (context.canPop()) {
      context.pop(true);
    } else {
      context.go(
        viewpointMapLink(data.layout.spotId, vp: viewpoint.id, nav: true),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final profile = path.profile;
    final first = path.line.isEmpty ? viewpoint.point : path.line.first;
    final startHeight = profile?.samples
        .map((s) => s.elevationM)
        .whereType<double>()
        .firstOrNull;
    final endHeight = viewpoint.elevationM;
    final start = pathStartName(path);
    final scene = MapScene(
      lines: [
        SceneLine(
          id: path.id,
          points: path.line,
          color: AppColors.primary,
          dashed: true,
        ),
      ],
      pins: [
        ScenePin(
          id: 'start',
          at: first,
          label: startHeight == null
              ? start
              : l.s2908_start(start, formatMeters(startHeight)),
          color: AppColors.success,
          style: PinStyle.gps,
        ),
        ScenePin(
          id: viewpoint.id,
          at: viewpoint.point,
          label: endHeight == null
              ? vpLabel(viewpoint)
              : formatMeters(endHeight),
          color: zoneColor(data, viewpoint.zoneId),
        ),
      ],
      hillshade: false,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            path.name,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: AppSpace.s3),
          SizedBox(
            height: ViewpointRouteScreen.mapHeight,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.xl),
              child: AppMap(
                scene: scene,
                initial: GeoBounds.of([...path.line, viewpoint.point])
                    .padded(60),
                credit: MapCredit.base,
                interactive: false,
              ),
            ),
          ),
          if (profile != null) ...[
            const SizedBox(height: AppSpace.s3),
            VpFactRow(
              tiles: [
                VpFactTile(
                  label: l.s2908_distance,
                  value: formatMeters(profile.lengthM),
                ),
                VpFactTile(
                  label: l.s2908_ascent,
                  value: formatMeters(profile.ascentM),
                ),
                VpFactTile(
                  label: l.s2908_walk,
                  value: l.s2908_walkMinutes(walkMinutes(profile)),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.s3),
            ElevationProfileChart(profile: profile),
          ],
          const SizedBox(height: AppSpace.s4),
          AppButton.outline(
            l.spotDirections,
            icon: const AppIcon(AppIcons.directions, size: 16),
            size: AppButtonSize.small,
            onPressed: () => unawaited(
              openDirectionsTo(
                context,
                ref,
                name: viewpoint.name,
                at: viewpoint.point,
                onInApp: () => _navigate(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
