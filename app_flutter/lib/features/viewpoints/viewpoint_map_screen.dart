// lib/features/viewpoints/viewpoint_map_screen.dart
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/spot_walks/walk_collect_chip.dart';
import 'package:photobooking/features/spot_walks/walk_consent_sheet.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';
import 'package:photobooking/features/viewpoints/floor_rail.dart';
import 'package:photobooking/features/viewpoints/internal/internal_map_layer.dart';
import 'package:photobooking/features/viewpoints/nav/live_map_controller.dart';
import 'package:photobooking/features/viewpoints/nav/nav_guide.dart';
import 'package:photobooking/features/viewpoints/nav/nav_panel.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/features/viewpoints/viewpoint_list_sheet.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_scene.dart';
import 'package:photobooking/features/viewpoints/viewpoint_paths.dart';
import 'package:photobooking/features/viewpoints/viewpoint_sheet.dart';

/// S29.07: the viewpoints of one spot on a real map (borders and walking
/// paths, zones, clustered pins, 3D, floors) with a draggable list, the user's
/// own live position and the way to the spot or a viewpoint
/// ([LiveMapController]). A collector (staff `creator` or
/// `admin`) gets the internal layer around it: draft pins, the offline queue
/// strip, the list and the "Thêm chỗ đứng" button (S29.07-internal); nobody
/// else reads a staff route here. The internal map follows and guides nobody.
class ViewpointMapScreen extends ConsumerStatefulWidget {
  const ViewpointMapScreen({
    super.key,
    required this.spotId,
    this.focusViewpointId,
    this.navigate = false,
    this.internalLayerBuilder,
  });

  final String spotId;

  /// The collector's tools over the map; defaults to [InternalMapLayer].
  final Widget Function(BuildContext context, SpotViewpoints data)?
  internalLayerBuilder;

  /// Opens this viewpoint's sheet after the first frame (`?vp=`), or guides to
  /// it with [navigate].
  final String? focusViewpointId;

  /// Starts guiding at once (`?nav=1`): to [focusViewpointId], else to the spot.
  final bool navigate;

  @override
  ConsumerState<ViewpointMapScreen> createState() => _ViewpointMapScreenState();
}

class _ViewpointMapScreenState extends ConsumerState<ViewpointMapScreen>
    with WidgetsBindingObserver {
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
  // What a one-shot fix is for: the "Gần tôi" sort, or centring the internal
  // map ("Vị trí của tôi" of a collector).
  var _fixForSort = false;

  late final LiveMapController _live;
  // The camera goes with the user until they move the map.
  var _follow = true;
  // The next position is framed anew, not only panned to.
  var _aim = true;
  MapPoint? _panned;
  var _mapShown = false;
  // The consent screen is open.
  var _askingWalk = false;
  var _graceOver = false;
  Timer? _grace;

  static const _panStepM = 2.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final provider = liveMapControllerProvider(widget.spotId);
    ref.listenManual(provider, _onLive);
    _live = ref.read(provider.notifier);
    ref
      ..listenManual(spotProvider(widget.spotId), (_, next) {
        if (next.value case final spot?) _live.setSpot(spot);
      }, fireImmediately: true)
      ..listenManual(spotViewpointsProvider(widget.spotId), (_, next) {
        if (next.value case final data?) _refreshTarget(data);
      })
      // The role may be known only after the guiding began.
      ..listenManual(staffAccessProvider, (_, next) {
        if (next.value?.isCollector ?? false) _live.stop();
      });
  }

  @override
  void dispose() {
    _grace?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _live.setForeground(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // `inactive` is a passing state (a system dialog, the app switcher).
    if (state == AppLifecycleState.inactive) return;
    _live.setForeground(state == AppLifecycleState.resumed);
  }

  void _onLive(LiveMapState? old, LiveMapState now) {
    if (now.arrived && !(old?.arrived ?? false)) {
      unawaited(HapticFeedback.lightImpact());
    }
    if (now.fix != old?.fix) _followMe(now);
  }

  /// Takes the camera to the user: framed the first time, then only panned, so
  /// their zoom stays.
  void _followMe(LiveMapState s) {
    final me = s.me;
    if (!s.live || me == null || !_follow) return;
    if (_aim) {
      _aim = false;
      _panned = me;
      final target = s.target;
      if (target != null && distanceM(me, target.at) > kNavFarM) {
        // Both ends say more than the streets around the user.
        _fit(boundsOfPoints([me, target.at]));
      } else {
        _handle.moveTo(MapCamera(lat: me.lat, lng: me.lng, zoom: 16));
      }
      return;
    }
    final from = _panned;
    if (from != null && distanceM(from, me) < _panStepM) return;
    _panned = me;
    _handle.panTo(me);
  }

  void _unfollow() {
    if (_follow) setState(() => _follow = false);
  }

  /// "Vị trí của tôi": follows the user, again after they moved the map.
  /// The first time the user is asked whether the map may keep their walk,
  /// before the OS asks for the position.
  void _locateMe({NavTarget? target}) {
    if (_askingWalk) return;
    if (_walkConsentUnknown) {
      unawaited(_askWalkThenLocate(target));
    } else {
      _startLive(target);
    }
  }

  bool get _walkConsentUnknown {
    if (!ref.read(spotWalksEnabledProvider)) return false;
    final uid = ref.read(authRepositoryProvider).currentUser?.uid;
    return uid != null &&
        ref.read(walkConsentProvider(uid)) == WalkConsent.unknown;
  }

  /// Refusing is guided all the same; leaving without an answer starts
  /// nothing, and the next try asks again.
  Future<void> _askWalkThenLocate(NavTarget? target) async {
    _askingWalk = true;
    final WalkConsentAnswer answer;
    try {
      answer = await askWalkConsent(context, ref);
    } finally {
      _askingWalk = false;
    }
    if (!mounted || answer == WalkConsentAnswer.dismissed) return;
    // What came while the question was open: the role of a collector, whom
    // this map does not guide, and newer data of the target.
    if (ref.read(staffAccessProvider).value?.isCollector ?? false) return;
    _startLive(target);
    if (ref.read(spotViewpointsProvider(widget.spotId)).value
        case final data?) {
      _refreshTarget(data);
    }
  }

  void _startLive(NavTarget? target) {
    setState(() {
      _prompt = false;
      _follow = true;
    });
    _aim = true;
    unawaited(_live.start(target: target));
    _followMe(ref.read(liveMapControllerProvider(widget.spotId)));
  }

  void _navigateTo(NavTarget target) {
    if (mounted) _locateMe(target: target);
  }

  /// The camera fits the map when it has loaded, over anything asked before.
  void _onCameraIdle(MapViewport _) {
    if (_mapShown) return;
    _mapShown = true;
    if (_panned == null) return;
    _aim = true;
    _followMe(ref.read(liveMapControllerProvider(widget.spotId)));
  }

  static ViewpointNavTarget _toViewpoint(
    SpotViewpoints data,
    PublicViewpoint v,
  ) => ViewpointNavTarget(v, path: pathTo(v, data.layout.paths));

  /// A disk copy may lack the path or the borders the fresh copy has.
  void _refreshTarget(SpotViewpoints data) {
    final target = ref.read(liveMapControllerProvider(widget.spotId)).target;
    switch (target) {
      case null:
        break;
      case SpotNavTarget(:final spot):
        _live.updateTarget(SpotNavTarget(spot, borders: data.borders));
      case ViewpointNavTarget(:final viewpoint):
        final v = data.viewpoints
            .where((v) => v.id == viewpoint.id)
            .firstOrNull;
        if (v != null) _live.updateTarget(_toViewpoint(data, v));
    }
  }

  void _openMaps(MapPoint at) =>
      unawaited(ref.read(externalLauncherProvider).open(deviceMapsUri(at)));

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

  /// Frames [bounds] clear of the title and the collapsed sheet, and stays
  /// there.
  void _fit(GeoBounds? bounds) {
    if (bounds == null) return;
    _unfollow();
    final size = MediaQuery.sizeOf(context);
    // The panel of the guiding takes its own room, not the map's.
    final navigating =
        ref.read(liveMapControllerProvider(widget.spotId)).target != null;
    unawaited(
      _handle.fit(
        bounds,
        padding: EdgeInsets.fromLTRB(
          48,
          140,
          48,
          navigating ? 48 : size.height * vpSheetCollapsed + 24,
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
      onNavigate: () => _navigateTo(_toViewpoint(data, v)),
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
        _unfollow();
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

  void _focus(SpotViewpoints data, Spot? spot, {required bool internal}) {
    if (_focused) return;
    final id = widget.focusViewpointId;
    if (id == null) {
      if (!widget.navigate || internal || spot == null) return;
      _focused = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _navigateTo(SpotNavTarget(spot, borders: data.borders)),
      );
      return;
    }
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
      if (widget.navigate && !internal) {
        _navigateTo(_toViewpoint(data, v));
      } else {
        _open(data, v);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final async = ref.watch(spotViewpointsProvider(widget.spotId));
    final spotAsync = ref.watch(spotProvider(widget.spotId));
    final spot = spotAsync.value;
    // Without a border, a path or a viewpoint the map needs the spot itself.
    final loaded = async.value;
    final bare =
        loaded != null && loaded.viewpoints.isEmpty && !loaded.hasShape;
    final live = ref.watch(liveMapControllerProvider(widget.spotId));
    final guiding = live.target != null && !live.arrived;
    final isCollector =
        ref.watch(viewpointsEnabledProvider) &&
        ref.watch(staffAccessProvider).value?.isCollector == true;
    return ScreenCode(
      ScreenCodes.viewpointMap,
      child: PopScope(
        // Closing stops the position at once, not after the screen slid away.
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) _live.setForeground(false);
        },
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: AsyncView<SpotViewpoints?>(
                  value: bare && spot == null && spotAsync.isLoading
                      ? const AsyncLoading()
                      : async,
                  onRetry: () =>
                      ref.invalidate(spotViewpointsProvider(widget.spotId)),
                  isEmpty: (d) => d == null || (bare && spot == null),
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
                    _focus(data, spot, internal: isCollector);
                    return _body(
                      context,
                      data,
                      spot,
                      live,
                      bare: bare,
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
                        tooltip: guiding ? l.s2907_navClose : l.back,
                        icon: AppIcon(guiding ? AppIcons.close : AppIcons.back),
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
      ),
    );
  }

  Widget _body(
    BuildContext context,
    SpotViewpoints data,
    Spot? spot,
    LiveMapState live, {
    required bool bare,
    required bool offline,
    required bool internal,
  }) {
    final l = context.l10n;
    final size = MediaQuery.sizeOf(context);
    final floors = data.layout.floors;
    final floor = selectedFloor(data, _filter);
    final target = live.target;
    final guide = live.coarse || live.arrived ? null : live.guide;
    var scene = bare
        ? buildBareScene(spot!, tilted: _tilted, shapeColor: _shapeColor)
        : buildCustomerScene(
            data,
            _filter,
            tilted: _tilted,
            shapeColor: _shapeColor,
            showPaths: _showPaths,
          );
    if (target != null) {
      scene = buildNavScene(
        scene,
        data,
        target,
        guide,
        shapeColor: _shapeColor,
      );
    }
    scene = withMe(scene, live);
    final home = bare
        ? GeoBounds.around(
            MapPoint(lat: spot!.lat, lng: spot.lng),
            spot.radiusM.toDouble(),
          )
        : shapeBounds(data)!;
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
        circles: scene.circles,
        blocks: scene.blocks,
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
    // sit at the bottom instead (mock S29.07-internal). While guiding, the
    // panel stands under the map, not over it.
    final sheetTop = internal
        ? internalMapDock
        : target != null
        ? 0.0
        : size.height * vpSheetCollapsed;
    final map = Stack(
      children: [
        Positioned.fill(
          child: AppMap(
            scene: scene,
            initial: home,
            credit: MapCredit.terrain,
            fullCredit: data.layout.attribution,
            attributionBottom: internal ? AppSpace.s5 : sheetTop + AppSpace.s1,
            controller: _handle,
            onTap: (t) => _onTap(data, t),
            onCameraIdle: _onCameraIdle,
            onUserMove: _unfollow,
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
                    name: target != null && !live.arrived
                        ? l.s2907_nav
                        : spot?.name ?? '',
                    suffix: target != null
                        ? null
                        : internal
                        ? l.s2907_internalCount(data.viewpoints.length, drafts)
                        : floor != null
                        ? l.s2907_floorTitle(floor.name)
                        : data.viewpoints.isEmpty
                        ? null
                        : l.s2907_count(data.viewpoints.length),
                  ),
                  const WalkCollectChip(),
                  if (target == null &&
                      !bare &&
                      floors.isEmpty &&
                      data.layout.zones.isNotEmpty) ...[
                    const SizedBox(height: AppSpace.s2),
                    _ZoneChips(
                      data: data,
                      zoneId: _filter.zoneId,
                      onZone: (id) => _setFilter(data, MapFilter(zoneId: id)),
                    ),
                  ],
                  if (target == null &&
                      data.layout.paths.any((p) => p.line.length >= 2)) ...[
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
        if (floors.isNotEmpty && target == null)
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
          child: MapRoundButton(
            key: const Key('vp-recenter'),
            tooltip: l.s2907_recenter,
            icon: AppIcons.map,
            onPressed: () => _fit(home),
          ),
        ),
        Positioned(
          right: AppSpace.s3,
          bottom: sheetTop + AppSpace.s6,
          child: Column(
            children: [
              MapRoundButton(
                key: const Key('vp-my-location'),
                tooltip: l.s2907_myLocation,
                icon: AppIcons.myLocation,
                selected: live.live && _follow,
                onPressed: internal
                    ? () => unawaited(_needLocation(sort: false))
                    : _locateMe,
              ),
              const SizedBox(height: AppSpace.s2),
              MapRoundButton(
                key: const Key('vp-tilt'),
                tooltip: l.s2907_tilt,
                icon: AppIcons.threeDRotation,
                selected: _tilted,
                onPressed: _toggleTilt,
              ),
            ],
          ),
        ),
        if (_prompt || live.blocked)
          Positioned(
            left: AppSpace.s3,
            right: AppSpace.s3,
            // Clear of the attribution line, which is always shown.
            bottom: sheetTop + AppSpace.s8,
            child: LocationPromptCard(
              state: _requesting || live.asking
                  ? LocationPromptState.requesting
                  : LocationPromptState.ask,
              onAllow: () => unawaited(_prompt ? _allow() : _live.allow()),
              onLater: () {
                if (_prompt) {
                  setState(() => _prompt = false);
                } else {
                  _live.stop();
                }
              },
            ),
          ),
        if (internal)
          Positioned.fill(
            child:
                widget.internalLayerBuilder?.call(context, data) ??
                InternalMapLayer(spotId: widget.spotId),
          )
        else if (target == null)
          Positioned.fill(
            child: ViewpointListSheet(
              data: data,
              filter: _filter,
              rows: rows,
              sort: _sort,
              onSort: (s) => unawaited(_sortBy(s)),
              onOpen: (v) => _open(data, v),
              empty: spot != null && (bare || live.live)
                  ? _SpotCard(
                      spot: spot,
                      live: live,
                      bare: bare,
                      onNavigate: () => _navigateTo(
                        SpotNavTarget(spot, borders: data.borders),
                      ),
                    )
                  : null,
            ),
          ),
      ],
    );
    return Column(
      children: [
        // Always the first child: the map stays the same one when the panel
        // comes.
        Expanded(child: map),
        if (target != null)
          NavPanel(
            state: live,
            onMaps: () => _openMaps(target.at),
            onStop: _live.stop,
            onDone: _live.clearTarget,
            onViewpoint: switch (target) {
              ViewpointNavTarget(:final viewpoint) => () {
                _live.clearTarget();
                _open(data, viewpoint);
              },
              SpotNavTarget() => null,
            },
          ),
      ],
    );
  }
}

/// S29.07-live and -bare: the sheet of a spot without viewpoints, with how far
/// it is and the button that guides there.
class _SpotCard extends StatelessWidget {
  const _SpotCard({
    required this.spot,
    required this.live,
    required this.bare,
    required this.onNavigate,
  });

  final Spot spot;
  final LiveMapState live;
  final bool bare;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final me = live.me;
    final at = MapPoint(lat: spot.lat, lng: spot.lng);
    final distance = me == null ? null : navDistance(distanceM(me, at));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          spot.name,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          distance == null
              ? (bare ? l.s2907_bare : l.s2907_empty)
              : live.coarse
              ? l.s2907_awayCoarse(distance)
              : l.s2907_away(
                  distance,
                  headingLabel(l, bearingDeg(me!, at).round()).toLowerCase(),
                ),
          key: const Key('vp-list-empty'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: context.mutedForeground,
          ),
        ),
        const SizedBox(height: AppSpace.s3),
        AppButton.primary(
          l.s2907_nav,
          key: const Key('vp-navigate'),
          icon: const AppIcon(AppIcons.nearMe, size: 18),
          onPressed: onNavigate,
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
