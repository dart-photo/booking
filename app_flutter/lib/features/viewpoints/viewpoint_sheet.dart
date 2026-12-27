// lib/features/viewpoints/viewpoint_sheet.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/organizer/organizer_providers.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/spots/spot_format.dart';
import 'package:photobooking/features/viewpoints/nav/directions_sheet.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/features/viewpoints/viewpoint_paths.dart';

/// S29.08 sheet of one viewpoint: photos, facts, how to get there and
/// "Tìm thợ chụp ở đây". [spot] may be null while it is still loading; the
/// ticket chip then stays inert. [onNavigate] guides the user to the viewpoint
/// on the map below, from here or from S29.08-route.
Future<void> showViewpointSheet(
  BuildContext context,
  Spot? spot,
  SpotViewpoints data,
  PublicViewpoint viewpoint, {
  required VoidCallback onNavigate,
}) => showAppSheet<void>(
  context,
  builder: (sheet) => _ViewpointSheet(
    host: context,
    sheet: sheet,
    spot: spot,
    data: data,
    viewpoint: viewpoint,
    onNavigate: onNavigate,
  ),
);

/// A small tile: label over a bold value (mock `.vst`).
class VpFactTile extends StatelessWidget {
  const VpFactTile({super.key, required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s2,
          vertical: AppSpace.s2,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: context.mutedForeground,
              ),
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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

/// Three [VpFactTile]s in a row.
class VpFactRow extends StatelessWidget {
  const VpFactRow({super.key, required this.tiles});

  final List<VpFactTile> tiles;

  @override
  Widget build(BuildContext context) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpace.s2),
          Expanded(child: tiles[i]),
        ],
      ],
    ),
  );
}

class _ViewpointSheet extends ConsumerWidget {
  const _ViewpointSheet({
    required this.host,
    required this.sheet,
    required this.spot,
    required this.data,
    required this.viewpoint,
    required this.onNavigate,
  });

  /// The screen the sheet was opened from: its router and messenger outlive
  /// the sheet.
  final BuildContext host;
  final BuildContext sheet;
  final Spot? spot;
  final SpotViewpoints data;
  final PublicViewpoint viewpoint;
  final VoidCallback onNavigate;

  String get _spotId => data.layout.spotId;

  void _close() => Navigator.of(sheet).pop();

  Future<void> _route() async {
    final router = GoRouter.of(host);
    _close();
    final navigate = await router.push<bool>(
      '/spots/${Uri.encodeComponent(_spotId)}/map/route'
      '?vp=${Uri.encodeQueryComponent(viewpoint.id)}',
    );
    if (navigate ?? false) onNavigate();
  }

  void _directions(WidgetRef ref) {
    _close();
    unawaited(
      openDirectionsTo(
        host,
        ref,
        name: viewpoint.name,
        at: viewpoint.point,
        onInApp: onNavigate,
      ),
    );
  }

  /// Back to the S29.02 below (keeping its date chip), else to a fresh one.
  void _findProviders() {
    final router = GoRouter.of(host);
    final target = '/spots/${Uri.encodeComponent(_spotId)}';
    final matches = router.routerDelegate.currentConfiguration.matches;
    final at = matches.lastIndexWhere((m) => m.matchedLocation == target);
    _close();
    if (at >= 0 && at < matches.length - 1) {
      for (var i = matches.length - 1; i > at; i--) {
        router.pop();
      }
    } else if (at < 0) {
      router.go(target);
    }
  }

  void _tickets() {
    final router = GoRouter.of(host);
    _close();
    unawaited(router.push('/spots/${Uri.encodeComponent(_spotId)}/tickets'));
  }

  Future<void> _share() async {
    final l = host.l10n;
    final messenger = ScaffoldMessenger.maybeOf(host);
    await copyViewpointLink(_spotId, viewpoint.id);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l.spotLinkCopied)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final v = viewpoint;
    final onSale = ref.watch(entryEventProvider(_spotId)).value;
    final ticketed = spot?.ticketedWith(onSale) ?? false;
    SpotFloor? floor;
    for (final f in data.layout.floors) {
      if (f.code == v.floorCode) floor = f;
    }
    SpotZone? zone;
    for (final z in data.layout.zones) {
      if (z.id == v.zoneId) zone = z;
    }
    final months = monthsLabel(l, v.bestMonths);
    final description = v.description;
    final note = v.accessNote;
    return SingleChildScrollView(
      key: const Key('vp-sheet'),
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
          if (v.photos.isNotEmpty) ...[
            _PhotoGrid(photos: v.photos),
            const SizedBox(height: AppSpace.s3),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  v.name,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                ),
              ),
              IconButton(
                key: const Key('vp-share'),
                tooltip: l.s2908_share,
                icon: const AppIcon(AppIcons.share),
                onPressed: () => unawaited(_share()),
              ),
            ],
          ),
          if (zone != null || floor != null) ...[
            const SizedBox(height: AppSpace.s1),
            Align(
              alignment: Alignment.centerLeft,
              child: _Tag(
                label: floor?.name ?? zone!.name,
                dot: floor == null ? zone!.color : null,
              ),
            ),
          ],
          const SizedBox(height: AppSpace.s3),
          VpFactRow(
            tiles: [
              if (floor != null)
                VpFactTile(label: l.s2908_floor, value: floor.name)
              else
                VpFactTile(
                  label: l.s2908_elevation,
                  value: v.elevationM == null
                      ? '—'
                      : formatMeters(v.elevationM!),
                ),
              if (v.headingDeg != null)
                VpFactTile(
                  label: l.s2908_heading,
                  value: headingLabel(l, v.headingDeg!),
                ),
              if (v.bestTimes.isNotEmpty)
                VpFactTile(
                  label: l.s2908_bestTime,
                  value: bestTimeLabel(l, v.bestTimes.first),
                ),
            ],
          ),
          if (description != null && description.isNotEmpty) ...[
            const SizedBox(height: AppSpace.s3),
            Text(description, style: theme.textTheme.bodyMedium),
          ],
          if (months != null || v.needsTicket || note != null) ...[
            const SizedBox(height: AppSpace.s3),
            Wrap(
              spacing: AppSpace.s2,
              runSpacing: AppSpace.s2,
              children: [
                if (months != null) _Tag(label: months),
                if (v.needsTicket)
                  _Tag(
                    key: const Key('vp-ticket'),
                    label: l.s2908_ticket,
                    icon: ticketed ? AppIcons.ticket : null,
                    onTap: ticketed ? _tickets : null,
                  ),
                if (note != null && note.isNotEmpty)
                  _Tag(label: note, icon: AppIcons.directionsWalk),
              ],
            ),
          ],
          const SizedBox(height: AppSpace.s4),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: AppButton.outline(
                  l.s2908_path,
                  icon: const AppIcon(AppIcons.directionsWalk, size: 16),
                  size: AppButtonSize.small,
                  onPressed: () => pathTo(v, data.layout.paths) != null
                      ? unawaited(_route())
                      : _directions(ref),
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                flex: 3,
                child: AppButton.primary(
                  l.s2908_findProviders,
                  size: AppButtonSize.small,
                  onPressed: _findProviders,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A rounded pill (mock `.ptag` / `.dl span`), tappable when [onTap] is set.
class _Tag extends StatelessWidget {
  const _Tag({super.key, required this.label, this.dot, this.icon, this.onTap});

  final String label;
  final Color? dot;
  final IconData? icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.full),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s3,
            vertical: AppSpace.s1,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dot != null) ...[
                DecoratedBox(
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                  child: const SizedBox.square(dimension: 8),
                ),
                const SizedBox(width: AppSpace.s2),
              ],
              if (icon != null) ...[
                AppIcon(icon!, size: 14),
                const SizedBox(width: AppSpace.s1),
              ],
              Flexible(child: Text(label, style: theme.textTheme.labelMedium)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Up to three photos in the mock's grid (one tall, two stacked); the badge
/// counts the ones not shown. Tap opens the full-screen pager.
class _PhotoGrid extends StatelessWidget {
  const _PhotoGrid({required this.photos});

  final List<PublicPhoto> photos;

  static const double height = 132;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final shown = photos.take(3).toList();
    final more = photos.length - shown.length;

    Widget cell(int i, {bool badge = false}) => ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: GestureDetector(
        key: Key('vp-photo-$i'),
        behavior: HitTestBehavior.opaque,
        onTap: () => unawaited(_openPager(context, photos, i)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            NetworkPhoto(url: shown[i].thumbUrl, retry: false),
            if (badge && more > 0)
              ColoredBox(
                color: AppColors.overlay,
                child: Center(
                  child: Text(
                    l.s2908_morePhotos(more),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    const gap = SizedBox(width: AppSpace.s2, height: AppSpace.s2);
    final Widget grid = switch (shown.length) {
      1 => cell(0),
      2 => Row(
        children: [
          Expanded(child: cell(0)),
          gap,
          Expanded(child: cell(1)),
        ],
      ),
      _ => Row(
        children: [
          Expanded(flex: 3, child: cell(0)),
          gap,
          Expanded(
            flex: 2,
            child: Column(
              children: [
                Expanded(child: cell(1)),
                gap,
                Expanded(child: cell(2, badge: true)),
              ],
            ),
          ),
        ],
      ),
    };
    return SizedBox(height: height, child: grid);
  }
}

Future<void> _openPager(
  BuildContext context,
  List<PublicPhoto> photos,
  int index,
) => Navigator.of(context, rootNavigator: true).push<void>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => _PhotoPager(photos: photos, index: index),
  ),
);

class _PhotoPager extends StatefulWidget {
  const _PhotoPager({required this.photos, required this.index});

  final List<PublicPhoto> photos;
  final int index;

  @override
  State<_PhotoPager> createState() => _PhotoPagerState();
}

class _PhotoPagerState extends State<_PhotoPager> {
  late final _controller = PageController(initialPage: widget.index);
  late var _page = widget.index;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            key: const Key('vp-photo-pager'),
            controller: _controller,
            itemCount: widget.photos.length,
            onPageChanged: (i) => setState(() => _page = i),
            itemBuilder: (_, i) => InteractiveViewer(
              child: NetworkPhoto(
                url: widget.photos[i].url,
                fit: BoxFit.contain,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s3),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('vp-photo-close'),
                    tooltip: l.bookClose,
                    color: Colors.white,
                    icon: const AppIcon(AppIcons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const Spacer(),
                  Text(
                    l.s2908_photoCount(_page + 1, widget.photos.length),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
