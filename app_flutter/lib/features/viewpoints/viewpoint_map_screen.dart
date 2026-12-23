// lib/features/viewpoints/viewpoint_map_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';
import 'package:photobooking/features/viewpoints/floor_rail.dart';
import 'package:photobooking/features/viewpoints/internal/internal_map_layer.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/features/viewpoints/viewpoint_list_sheet.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_scene.dart';
import 'package:photobooking/features/viewpoints/viewpoint_sheet.dart';

/// S29.07: the viewpoints of one spot on a real map (borders and walking
/// paths, zones, clustered pins, 3D, floors) with a draggable list. A collector (staff `creator` or
/// `admin`) gets the internal layer around it: draft pins, the offline queue
/// strip, the list and the "Thêm chỗ đứng" button (S29.07-internal); nobody
/// else reads a staff route here.
class ViewpointMapScreen extends ConsumerStatefulWidget {
  const ViewpointMapScreen({
    super.key,
    required this.spotId,
    this.focusViewpointId,
    this.internalLayerBuilder,
  });

  final String spotId;

  /// The collector's tools over the map; defaults to [InternalMapLayer].
  final Widget Function(BuildContext context, SpotViewpoints data)?
  internalLayerBuilder;

  /// Opens this viewpoint's sheet after the first frame (`?vp=`).
  final String? focusViewpointId;

  @override
  ConsumerState<ViewpointMapScreen> createState() => _ViewpointMapScreenState();
}

class _ViewpointMapScreenState extends ConsumerState<ViewpointMapScreen> {
  static const _offlineGrace = Duration(seconds: 2);

  final _handle = MapEngineController();
  var _filter = const MapFilter();
  var _sort = VpSort.highest;
  var _tilted = false;
  var _showPaths = true;
  MapPoint? _me;
  var _prompt = false;
  var _requesting = false;
  var _focused = false;
  // What a location fix is for: the "Gần tôi" sort, or centring the map
  // ("Vị trí của tôi").
  var _fixForSort = false;
  var _graceOver = false;
  Timer? _grace;

  @override
  void dispose() {
    _grace?.cancel();
    super.dispose();
  }

  // The repository answers a failed fetch with the disk copy again, so a
  // copy that is still from disk after a short wait means offline.
  void _watchOffline(bool fromDisk) {
    if (!fromDisk) {
      _grace?.cancel();
      _grace = null;
      _graceOver = false;
    } else if (_grace == null && !_graceOver) {
      _grace = Timer(_offlineGrace, () {
        if (mounted) setState(() => _graceOver = true);
      });
    }
  }

  DateTime get _nowUtc => ref.read(clockProvider)().toUtc();

  Color get _shapeColor => Theme.of(context).colorScheme.primary;

  void _fitFilter(SpotViewpoints data) {
    final scene = buildCustomerScene(
      data,
      _filter,
      tilted: false,
      shapeColor: _shapeColor,
    );
    _fit(boundsOfPoints([for (final p in scene.pins) p.at]));
  }

  /// Frames [bounds] clear of the title and the collapsed sheet.
  void _fit(GeoBounds? bounds) {
    if (bounds == null) return;
    final size = MediaQuery.sizeOf(context);
    unawaited(
      _handle.fit(
        bounds,
        padding: EdgeInsets.fromLTRB(
          48,
          140,
          48,
          size.height * vpSheetCollapsed + 24,
        ),
      ),
    );
  }

  void _setFilter(SpotViewpoints data, MapFilter f) {
    setState(() => _filter = f);
    _fitFilter(data);
  }

  void _toggleTilt() {
    setState(() => _tilted = !_tilted);
    unawaited(_handle.setTilted(_tilted));
  }

  void _open(SpotViewpoints data, PublicViewpoint v) => unawaited(
    showViewpointSheet(
      context,
      ref.read(spotProvider(widget.spotId)).value,
      data,
      v,
    ),
  );

  void _onTap(SpotViewpoints data, MapTap tap) {
    switch (tap) {
      case PinTapped(:final pinId):
        final v = data.viewpoints.where((v) => v.id == pinId).firstOrNull;
        if (v == null) {
          _openInternalPin(pinId);
          return;
        }
        final floor = selectedFloor(data, _filter);
        final code = v.floorCode;
        final known = data.layout.floors.any((f) => f.code == code);
        if (floor != null && known && code != floor.code) {
          _setFilter(data, MapFilter(floorCode: code));
        } else {
          _open(data, v);
        }
      case ClusterTapped(:final at):
        unawaited(_handle.zoomIn(at));
      case MapTapped():
        break;
    }
  }

  // A draft or waiting pin of the collector: an own row is edited, another
  // creator's waiting row is reviewed (admin only; the pins only exist then).
  void _openInternalPin(String id) {
    final access = ref.read(staffAccessProvider).value;
    if (access == null || !access.isCollector) return;
    final row = ref
        .read(internalSpotRowsProvider(widget.spotId))
        .value
        ?.where((r) => r.id == id)
        .firstOrNull;
    if (row == null) return;
    final uid = ref.read(authStateProvider).value?.uid;
    final mine = row.createdBy == uid;
    final path = mine ? 'edit' : 'review';
    if (!mine && !access.isAdmin) return;
    unawaited(context.push('/internal/viewpoints/${row.id}/$path'));
  }

  Future<void> _sortBy(VpSort s) async {
    if (s != VpSort.nearMe) {
      setState(() {
        _sort = s;
        _prompt = false;
      });
      return;
    }
    await _needLocation(sort: true);
  }

  /// Asks for the device position only when the customer acts (S02.04): a
  /// granted permission locates at once, otherwise the prompt card asks. The
  /// position stays on the device.
  Future<void> _needLocation({required bool sort}) async {
    _fixForSort = sort;
    if (_me != null) {
      setState(() {
        _prompt = false;
        _useFix(_me!);
      });
      return;
    }
    final repo = ref.read(locationRepositoryProvider);
    final status = await repo.permissionStatus();
    if (!mounted) return;
    if (status == LocationPermissionStatus.granted) {
      await _locate();
    } else {
      setState(() => _prompt = true);
    }
  }

  Future<void> _locate() async {
    final fix = await ref.read(locationRepositoryProvider).currentFix();
    if (!mounted) return;
    setState(() {
      _prompt = false;
      if (fix != null) {
        _me = MapPoint(lat: fix.lat, lng: fix.lng);
        _useFix(_me!);
      }
    });
  }

  void _useFix(MapPoint me) {
    if (_fixForSort) {
      _sort = VpSort.nearMe;
    } else {
      _handle.moveTo(MapCamera(lat: me.lat, lng: me.lng, zoom: 16));
    }
  }

  Future<void> _allow() async {
    setState(() => _requesting = true);
    try {
      final status = await ref.read(locationRepositoryProvider).request();
      if (!mounted) return;
      setState(() => _requesting = false);
      if (status == LocationPermissionStatus.granted) {
        await _locate();
      } else {
        setState(() => _prompt = false);
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _requesting = false;
          _prompt = false;
        });
      }
    }
  }

  void _focus(SpotViewpoints data) {
    final id = widget.focusViewpointId;
    if (id == null || _focused) return;
    // A disk copy may predate the viewpoint; wait for a copy that has it.
    final v = data.viewpoints.where((v) => v.id == id).firstOrNull;
    if (v == null) return;
    _focused = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final code = v.floorCode;
      if (data.layout.floors.any((f) => f.code == code)) {
        setState(() => _filter = MapFilter(floorCode: code));
      }
      _open(data, v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final async = ref.watch(spotViewpointsProvider(widget.spotId));
    final spotName = ref.watch(spotProvider(widget.spotId)).value?.name ?? '';
    final isCollector =
        ref.watch(viewpointsEnabledProvider) &&
        ref.watch(staffAccessProvider).value?.isCollector == true;
    return ScreenCode(
      ScreenCodes.viewpointMap,
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: AsyncView<SpotViewpoints?>(
                value: async,
                onRetry: () =>
                    ref.invalidate(spotViewpointsProvider(widget.spotId)),
                isEmpty: (d) =>
                    d == null || (d.viewpoints.isEmpty && !d.hasShape),
                empty: (_) => Center(child: Text(l.s2907_empty)),
                skeleton: (_) => const Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: EdgeInsets.all(AppSpace.s4),
                    child: ViewpointRowsSkeleton(),
                  ),
                ),
                data: (context, data) {
                  _watchOffline(data!.fromDisk);
                  _focus(data);
                  return _body(
                    context,
                    data,
                    spotName,
                    offline: data.fromDisk && (async.hasError || _graceOver),
                    internal: isCollector,
                  );
                },
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s3),
                  child: Material(
                    color: Theme.of(context).colorScheme.surface,
                    shape: CircleBorder(
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                    child: IconButton(
                      key: const Key('vp-back'),
                      tooltip: l.back,
                      icon: const AppIcon(AppIcons.back),
                      onPressed: () => context.canPop()
                          ? context.pop()
                          : context.go('/spots/${widget.spotId}'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    SpotViewpoints data,
    String spotName, {
    required bool offline,
    required bool internal,
  }) {
    final l = context.l10n;
    final size = MediaQuery.sizeOf(context);
    final floors = data.layout.floors;
    final floor = selectedFloor(data, _filter);
    var scene = buildCustomerScene(
      data,
      _filter,
      tilted: _tilted,
      shapeColor: _shapeColor,
      showPaths: _showPaths,
    );
    // Internal mode: the caller's drafts and waiting rows join the pins (the
    // server decides what a creator or admin may see; a failed read just
    // shows none).
    var drafts = 0;
    if (internal) {
      final rows =
          ref.watch(internalSpotRowsProvider(widget.spotId)).value ?? const [];
      final pending = internalPendingRows(
        rows,
        uid: ref.watch(authStateProvider).value?.uid ?? '',
        admin: ref.watch(staffAccessProvider).value?.isAdmin ?? false,
      );
      drafts = pending.length;
      scene = MapScene(
        areas: scene.areas,
        lines: scene.lines,
        pins: [
          ...scene.pins,
          ...internalPins(
            pending,
            l,
            zoneColor: (zoneId) => zoneColor(data, zoneId),
          ),
        ],
        clusterPins: scene.clusterPins,
        hillshade: scene.hillshade,
        tilted: scene.tilted,
      );
    }
    final rows = sortViewpoints(
      listedViewpoints(data, _filter),
      _sort,
      me: _me,
      nowUtc: _nowUtc,
      floors: floors,
    );
    // Internal mode has no list sheet: the queue strip and the primary button
    // sit at the bottom instead (mock S29.07-internal).
    final sheetTop = internal
        ? internalMapDock
        : size.height * vpSheetCollapsed;
    return Stack(
      children: [
        Positioned.fill(
          child: AppMap(
            scene: scene,
            // Not null: the empty state covers a spot with nothing to draw.
            initial: shapeBounds(data)!,
            credit: MapCredit.terrain,
            fullCredit: data.layout.attribution,
            attributionBottom: internal ? AppSpace.s5 : sheetTop + AppSpace.s1,
            controller: _handle,
            onTap: (t) => _onTap(data, t),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.s3 + 48,
                AppSpace.s3,
                AppSpace.s3,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _TitlePill(
                    name: spotName,
                    suffix: internal
                        ? l.s2907_internalCount(data.viewpoints.length, drafts)
                        : floor != null
                        ? l.s2907_floorTitle(floor.name)
                        : data.viewpoints.isEmpty
                        ? null
                        : l.s2907_count(data.viewpoints.length),
                  ),
                  if (floors.isEmpty && data.layout.zones.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s2),
                    _ZoneChips(
                      data: data,
                      zoneId: _filter.zoneId,
                      onZone: (id) => _setFilter(data, MapFilter(zoneId: id)),
                    ),
                  ],
                  if (data.layout.paths.any((p) => p.line.length >= 2)) ...[
                    const SizedBox(height: AppSpace.s2),
                    AppChip(
                      key: const Key('vp-paths'),
                      label: l.s2907_paths,
                      selected: _showPaths,
                      leading: const AppIcon(AppIcons.directionsWalk, size: 14),
                      onChanged: (_) =>
                          setState(() => _showPaths = !_showPaths),
                    ),
                  ],
                  // Under the title, so the attribution line above the sheet
                  // stays visible.
                  if (offline) ...[
                    const SizedBox(height: AppSpace.s2),
                    const OfflineStrip(),
                  ],
                ],
              ),
            ),
          ),
        ),
        if (floors.isNotEmpty)
          Positioned(
            right: AppSpace.s3,
            top: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 72),
                child: FloorRail(
                  floors: floors,
                  selected: floor?.code,
                  onFloor: (c) => _setFilter(data, MapFilter(floorCode: c)),
                  onAll: () =>
                      _setFilter(data, const MapFilter(allFloors: true)),
                ),
              ),
            ),
          ),
        // Opposite the other map buttons: on a floored spot the rail already
        // fills the right edge of a short screen.
        Positioned(
          left: AppSpace.s3,
          bottom: sheetTop + AppSpace.s6,
          child: _RoundButton(
            key: const Key('vp-recenter'),
            tooltip: l.s2907_recenter,
            icon: AppIcons.map,
            onPressed: () => _fit(shapeBounds(data)),
          ),
        ),
        Positioned(
          right: AppSpace.s3,
          bottom: sheetTop + AppSpace.s6,
          child: Column(
            children: [
              _RoundButton(
                key: const Key('vp-my-location'),
                tooltip: l.s2907_myLocation,
                icon: AppIcons.myLocation,
                onPressed: () => unawaited(_needLocation(sort: false)),
              ),
              const SizedBox(height: AppSpace.s2),
              _RoundButton(
                key: const Key('vp-tilt'),
                tooltip: l.s2907_tilt,
                icon: AppIcons.threeDRotation,
                selected: _tilted,
                onPressed: _toggleTilt,
              ),
            ],
          ),
        ),
        if (_prompt)
          Positioned(
            left: AppSpace.s3,
            right: AppSpace.s3,
            // Clear of the attribution line, which is always shown.
            bottom: sheetTop + AppSpace.s8,
            child: LocationPromptCard(
              state: _requesting
                  ? LocationPromptState.requesting
                  : LocationPromptState.ask,
              onAllow: () => unawaited(_allow()),
              onLater: () => setState(() => _prompt = false),
            ),
          ),
        if (internal)
          Positioned.fill(
            child:
                widget.internalLayerBuilder?.call(context, data) ??
                InternalMapLayer(spotId: widget.spotId),
          )
        else
          Positioned.fill(
            child: ViewpointListSheet(
              data: data,
              filter: _filter,
              rows: rows,
              sort: _sort,
              onSort: (s) => unawaited(_sortBy(s)),
              onOpen: (v) => _open(data, v),
            ),
          ),
      ],
    );
  }
}

/// "Đang ngoại tuyến" over the map, under the title.
class OfflineStrip extends StatelessWidget {
  const OfflineStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: DecoratedBox(
        key: const Key('vp-offline'),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s3,
            vertical: AppSpace.s1,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppIcon(
                AppIcons.cloudOff,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpace.s2),
              Text(
                context.l10n.s2907_offline,
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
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

class _TitlePill extends StatelessWidget {
  const _TitlePill({required this.name, required this.suffix});

  final String name;

  /// Null shows the name alone (no viewpoints to count).
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (suffix case final suffix?) ...[
              const SizedBox(width: AppSpace.s1),
              Text(
                suffix,
                maxLines: 1,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.mutedForeground,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ZoneChips extends StatelessWidget {
  const _ZoneChips({
    required this.data,
    required this.zoneId,
    required this.onZone,
  });

  final SpotViewpoints data;
  final String? zoneId;
  final ValueChanged<String?> onZone;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Semantics(
      label: l.s2907_zoneFilter,
      container: true,
      child: SizedBox(
        height: 40,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              AppChip(
                label: l.s2907_all,
                selected: zoneId == null,
                onChanged: (_) => onZone(null),
              ),
              for (final z in data.layout.zones) ...[
                const SizedBox(width: AppSpace.s2),
                AppChip(
                  label: z.name,
                  selected: zoneId == z.id,
                  leading: DecoratedBox(
                    decoration: BoxDecoration(
                      color: z.color,
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox.square(dimension: 8),
                  ),
                  onChanged: (_) => onZone(zoneId == z.id ? null : z.id),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
