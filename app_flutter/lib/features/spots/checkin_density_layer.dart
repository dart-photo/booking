// lib/features/spots/checkin_density_layer.dart
import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/checkins/checkin_providers.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/spots/spot_shape.dart';
import 'package:photobooking/data/spots/spot_shape_tiles.dart';
import 'package:photobooking/features/spots/checkin_density_analytics.dart';
import 'package:photobooking/features/spots/spot_shape_scene.dart';

/// The map asks again only once the camera has been still this long
/// (spec 12-12 §4.3), so a drag or a zoom (14 → 15 included) is one request.
const checkinDensityDebounce = Duration(milliseconds: 400);

/// The S29.13 chips: range in days (30, 90 or 365) and "Đúng mùa". Kept in a
/// provider so switching to the list and back keeps them.
@immutable
class CheckinDensityFilter {
  const CheckinDensityFilter({this.days = 90, this.inSeason = false});

  final int days;
  final bool inSeason;
}

class CheckinDensityFilterController extends Notifier<CheckinDensityFilter> {
  @override
  CheckinDensityFilter build() => const CheckinDensityFilter();

  void setDays(int days) =>
      state = CheckinDensityFilter(days: days, inSeason: state.inSeason);

  void toggleInSeason() =>
      state = CheckinDensityFilter(days: state.days, inSeason: !state.inSeason);
}

final checkinDensityFilterProvider =
    NotifierProvider<CheckinDensityFilterController, CheckinDensityFilter>(
      CheckinDensityFilterController.new,
    );

/// Heat input of one answer: `log(1 + n)` per cell (or per spot from zoom
/// 15), and the largest of them as the scale, so the busiest place of this
/// answer is the full accent at any zoom. Places with no check-in are left out.
({List<WeightedPoint> points, double maxWeight}) densityHeat(DensityPage page) {
  final points = [
    for (final c in page.cells)
      if (c.count > 0)
        WeightedPoint(lat: c.lat, lng: c.lng, weight: math.log(1 + c.count)),
    for (final s in page.spots)
      if (s.count > 0)
        WeightedPoint(lat: s.lat, lng: s.lng, weight: math.log(1 + s.count)),
  ];
  return (
    points: points,
    maxWeight: points.fold(0.0, (m, p) => math.max(m, p.weight)),
  );
}

/// S29.13: the check-in density map of S29.01 (spec 12-12 §5). Never shows a
/// user: cells and spot counts only, pins carry the spot's cover.
class CheckinDensityLayer extends ConsumerStatefulWidget {
  const CheckinDensityLayer({super.key, this.myLocation, this.onLocate});

  /// The viewer's approximate position, if known: the map starts there and
  /// "Vị trí của tôi" goes back to it. Never sent with the density call.
  final ({double lat, double lng})? myLocation;

  /// Asks for a position when [myLocation] is unknown.
  final VoidCallback? onLocate;

  @override
  ConsumerState<CheckinDensityLayer> createState() =>
      _CheckinDensityLayerState();
}

class _CheckinDensityLayerState extends ConsumerState<CheckinDensityLayer> {
  /// Viet Nam as a whole until the viewer's position is known.
  static const _vietnam = MapCamera(lat: 16.05, lng: 106.5, zoom: 5);

  final _camera = MapEngineController();
  late final MapCamera _start = widget.myLocation == null
      ? _vietnam
      : MapCamera(
          lat: widget.myLocation!.lat,
          lng: widget.myLocation!.lng,
          zoom: 11,
        );

  Timer? _debounce;
  MapViewport? _viewport;

  /// The style or its tiles did not load: counts show as a list instead.
  var _mapFailed = false;

  /// "Vị trí của tôi" was tapped before a position was known: move there as
  /// soon as one arrives.
  var _locatePending = false;
  var _seq = 0;
  var _loading = false;
  Object? _error;
  DensityPage? _page;

  /// Borders and walking paths in view (be#175), from zoom [spotShapeZoom].
  List<SpotShape> _shapes = const [];
  var _shapeSeq = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(CheckinDensityLayer old) {
    super.didUpdateWidget(old);
    final here = widget.myLocation;
    if (_locatePending && here != null && here != old.myLocation) {
      _locatePending = false;
      _camera.moveTo(MapCamera(lat: here.lat, lng: here.lng, zoom: 13));
    }
  }

  /// About what the start camera shows (a 256 px tile spans 360 / 2^zoom
  /// degrees, a phone screen about two tiles).
  GeoBounds _startBounds() {
    final half = 360 / math.pow(2, _start.zoom);
    return GeoBounds(
      west: math.max(-180, _start.lng - half),
      south: math.max(-90, _start.lat - half),
      east: math.min(180, _start.lng + half),
      north: math.min(90, _start.lat + half),
    );
  }

  /// No map to move: ask for the start area once, at spot level, so every
  /// row of the list has a name and a place to open.
  void _onMapError() {
    if (!mounted || _mapFailed) return;
    _debounce?.cancel();
    setState(() => _mapFailed = true);
    _viewport = MapViewport(
      bounds: _viewport?.bounds ?? _startBounds(),
      zoom: 15,
    );
    unawaited(_load());
  }

  void _onCameraIdle(MapViewport viewport) {
    if (_mapFailed) return;
    _viewport = viewport;
    _debounce?.cancel();
    _debounce = Timer(checkinDensityDebounce, () {
      unawaited(_load());
      unawaited(_loadShapes(viewport));
    });
  }

  /// The shapes of the spots in [viewport]. They are only extra detail: a tile
  /// that fails is left out and nothing is said.
  Future<void> _loadShapes(MapViewport viewport) async {
    final seq = ++_shapeSeq;
    if (viewport.zoom < spotShapeZoom) {
      if (_shapes.isNotEmpty) setState(() => _shapes = const []);
      return;
    }
    Future<List<SpotShape>> tile(ShapeTile t) async {
      try {
        return await ref.read(spotShapeTileProvider(t).future);
      } catch (_) {
        return const [];
      }
    }

    final tiles = await Future.wait(shapeTiles(viewport.bounds).map(tile));
    if (!mounted || seq != _shapeSeq) return;
    setState(() {
      // A spot across a tile edge comes with both tiles.
      _shapes = {
        for (final shapes in tiles)
          for (final s in shapes) s.spotId: s,
      }.values.toList();
    });
  }

  Future<void> _load() async {
    final viewport = _viewport;
    if (viewport == null || !mounted) return;
    _debounce?.cancel();
    final filter = ref.read(checkinDensityFilterProvider);
    final seq = ++_seq;
    setState(() => _loading = true);
    ref.read(checkinDensityAnalyticsProvider)('checkin_density_view', {
      'zoomBucket': checkinZoomBucket(viewport.zoom),
      'days': filter.days,
      'inSeason': filter.inSeason,
    });
    try {
      final page = await ref
          .read(checkinRepositoryProvider)
          .density(
            bounds: viewport.bounds,
            zoom: viewport.zoom,
            days: filter.days,
            inSeason: filter.inSeason,
          );
      // A newer request was sent meanwhile: this answer is stale.
      if (!mounted || seq != _seq) return;
      setState(() {
        _page = page;
        _error = null;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _seq) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  String _rangeLabel(BuildContext context, int days) {
    final l = context.l10n;
    return switch (days) {
      30 => l.s2913_days30,
      365 => l.s2913_days365,
      _ => l.s2913_days90,
    };
  }

  void _openSpot(DensitySpot spot) {
    ref.read(checkinDensityAnalyticsProvider)('checkin_density_spot_open', {
      'spotId': spot.spotId,
    });
    final days = ref.read(checkinDensityFilterProvider).days;
    showAppSheet<void>(
      context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Row(
            children: [
              _Cover(url: spot.coverUrl, size: 54, radius: AppRadius.lg),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      spot.name,
                      style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      ctx.l10n.s2913_spotCount(
                        spot.count,
                        _rangeLabel(ctx, days),
                      ),
                      style: Theme.of(ctx).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              SizedBox(
                width: 112,
                child: AppButton.primary(
                  ctx.l10n.s2913_openSpot,
                  size: AppButtonSize.small,
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    context.push('/spots/${spot.spotId}');
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _myLocation() {
    final here = widget.myLocation;
    if (here == null) {
      _locatePending = true;
      widget.onLocate?.call();
      return;
    }
    _camera.moveTo(MapCamera(lat: here.lat, lng: here.lng, zoom: 13));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? AppColorsDark.accent : AppColors.accent;
    final filter = ref.watch(checkinDensityFilterProvider);
    ref.listen(checkinDensityFilterProvider, (_, _) => unawaited(_load()));
    final engine = ref.watch(mapEngineProvider);

    final shapeColor = theme.colorScheme.primary;

    final page = _page;
    final heat = page == null
        ? (points: const <WeightedPoint>[], maxWeight: 0.0)
        : densityHeat(page);
    final pins = page?.precision == null
        ? [for (final s in page?.spots ?? const <DensitySpot>[]) if (s.count > 0) s]
        : const <DensitySpot>[];

    return ScreenCode(
      ScreenCodes.checkinDensity,
      child: Stack(
        children: [
          if (_mapFailed)
            Positioned.fill(
              top: 60,
              child: _OfflineList(
                spots: page == null ? const [] : pins,
                loading: _loading,
                rangeLabel: _rangeLabel(context, filter.days),
                onOpen: (spot) {
                  ref.read(checkinDensityAnalyticsProvider)(
                    'checkin_density_spot_open',
                    {'spotId': spot.spotId},
                  );
                  context.push('/spots/${spot.spotId}');
                },
              ),
            )
          else
          Positioned.fill(
            child: engine.heatmap(
              initialCamera: _start,
              points: heat.points,
              style: HeatStyle(
                color: accent,
                maxWeight: heat.maxWeight,
                // From zoom 15 the heat fades under the spot pins; while
                // loading the old heat stays, dimmed.
                opacity: (page != null && page.precision == null ? .35 : 1.0) *
                    (_loading ? .6 : 1.0),
              ),
              onCameraIdle: _onCameraIdle,
              onMapError: _onMapError,
              controller: _camera,
              areas: [
                for (final s in _shapes)
                  ...borderAreas(s.spotId, s.borders, shapeColor),
              ],
              lines: [
                for (final s in _shapes) ...pathLines(s.paths, shapeColor),
              ],
              markers: [
                for (final s in pins)
                  MapMarker(
                    id: s.spotId,
                    lat: s.lat,
                    lng: s.lng,
                    onTap: () => _openSpot(s),
                    child: _Pin(spot: s),
                  ),
              ],
            ),
          ),
          if (_loading)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                key: Key('density-progress'),
                minHeight: 2,
              ),
            ),
          Positioned(
            top: AppSpace.s3,
            left: 0,
            right: 0,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s3),
              child: Row(
                children: [
                  for (final days in const [30, 90, 365]) ...[
                    AppChip(
                      key: Key('density-days-$days'),
                      label: _rangeLabel(context, days),
                      selected: filter.days == days,
                      onChanged: (_) {
                        if (filter.days != days) {
                          ref
                              .read(checkinDensityFilterProvider.notifier)
                              .setDays(days);
                        }
                      },
                    ),
                    const SizedBox(width: AppSpace.s2),
                  ],
                  AppChip(
                    key: const Key('density-in-season'),
                    label: l.s2913_inSeason,
                    leading: const AppIcon(AppIcons.eco, size: 14),
                    selected: filter.inSeason,
                    onChanged: (_) => ref
                        .read(checkinDensityFilterProvider.notifier)
                        .toggleInSeason(),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: AppSpace.s3,
            top: 72,
            child: _RoundButton(
              key: const Key('density-my-location'),
              icon: AppIcons.myLocation,
              label: l.s2913_myLocation,
              onTap: _myLocation,
            ),
          ),
          if (_error != null ||
              (page != null && heat.points.isEmpty && !_mapFailed))
            Positioned(
              left: AppSpace.s4,
              right: AppSpace.s4,
              top: 120,
              child: _NoticeCard(
                key: Key(_error != null ? 'density-error' : 'density-none'),
                text: _error != null ? l.s2913_error : l.s2913_none,
                onRetry: _error != null ? () => unawaited(_load()) : null,
              ),
            ),
          if (!_mapFailed) ...[
          Positioned(
            left: AppSpace.s3,
            bottom: AppSpace.s8,
            child: _Legend(accent: accent),
          ),
          Positioned(
            left: AppSpace.s3,
            right: AppSpace.s3,
            bottom: AppSpace.s2,
            child: Text(
              l.s2913_attr,
              textAlign: TextAlign.right,
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
            ),
          ),
          ],
        ],
      ),
    );
  }
}

Color _surface(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColorsDark.surface
    : AppColors.surface;

Color _border(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColorsDark.border
    : AppColors.border;

/// "Ít [transparent → accent] Nhiều": words, not only colour.
class _Legend extends StatelessWidget {
  const _Legend({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final style = Theme.of(context).textTheme.labelSmall;
    return Container(
      key: const Key('density-legend'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s2h,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: _surface(context),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: _border(context)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l.s2913_legendLow, style: style),
          const SizedBox(width: AppSpace.s2),
          Container(
            width: 84,
            height: 8,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _border(context)),
              gradient: LinearGradient(
                colors: [
                  for (final a in const [0, .25, .55, 1.0])
                    accent.withValues(alpha: a.toDouble()),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpace.s2),
          Text(l.s2913_legendHigh, style: style),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({super.key, required this.text, this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s3),
      decoration: BoxDecoration(
        color: _surface(context),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: _border(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodySmall),
          ),
          if (onRetry != null)
            AppButton.text(context.l10n.retry, onPressed: onRetry),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: _surface(context),
        shape: CircleBorder(side: BorderSide(color: _border(context))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s2h),
            child: AppIcon(icon, size: 20),
          ),
        ),
      ),
    );
  }
}

/// A spot's cover in a circle, or a plain placeholder without one.
class _Cover extends StatelessWidget {
  const _Cover({required this.url, required this.size, this.radius});

  final String? url;
  final double size;

  /// Null draws a circle.
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final child = url == null || url!.isEmpty
        ? ColoredBox(
            color: _border(context),
            child: const Center(child: AppIcon(AppIcons.place, size: 18)),
          )
        : NetworkPhoto(url: url!, fit: BoxFit.cover);
    return SizedBox(
      width: size,
      height: size,
      child: radius == null
          ? ClipOval(child: child)
          : ClipRRect(
              borderRadius: BorderRadius.circular(radius!),
              child: child,
            ),
    );
  }
}

/// S29.13-pins: the spot's cover, 36 dp in a white ring, its count at the
/// bottom right.
class _Pin extends StatelessWidget {
  const _Pin({required this.spot});

  final DensitySpot spot;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${spot.name}, ${spot.count}',
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [BoxShadow(color: Color(0x66000000), blurRadius: 6)],
            ),
            padding: const EdgeInsets.all(2),
            child: _Cover(url: spot.coverUrl, size: 36),
          ),
          Positioned(
            right: -6,
            bottom: -4,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18),
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s1),
              decoration: BoxDecoration(
                color: _surface(context),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: _border(context)),
              ),
              child: Text(
                '${spot.count}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 10,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The density as a list when the map has no tiles (spec 12-12 §5 "mất
/// tile"): a note, then each spot with its count, tappable to S29.02.
class _OfflineList extends StatelessWidget {
  const _OfflineList({
    required this.spots,
    required this.loading,
    required this.rangeLabel,
    required this.onOpen,
  });

  final List<DensitySpot> spots;
  final bool loading;
  final String rangeLabel;
  final ValueChanged<DensitySpot> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          child: _NoticeCard(
            key: const Key('density-offline'),
            text: l.s2913_offline,
          ),
        ),
        if (!loading && spots.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpace.s4),
            child: Text(
              l.s2913_none,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: AppSpace.s2),
            children: [
              for (final s in spots)
                Material(
                  color: Colors.transparent,
                  child: ListTile(
                    key: Key('density-row-${s.spotId}'),
                    leading: _Cover(url: s.coverUrl, size: 40),
                    title: Text(s.name),
                    subtitle: Text(l.s2913_spotCount(s.count, rangeLabel)),
                    onTap: () => onOpen(s),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
