// lib/features/viewpoints/internal/internal_map_layer.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Every row of a spot the server shows the collector (their own, and for an
/// admin the others'), all statuses. Staff routes: read it only for a
/// collector.
final internalSpotRowsProvider = FutureProvider.autoDispose
    .family<List<StaffViewpoint>, String>((ref, spotId) async {
      final repo = ref.watch(staffViewpointsRepositoryProvider);
      final rows = <StaffViewpoint>[];
      String? after;
      do {
        final page = await repo.listSpot(spotId, after: after);
        rows.addAll(page.items);
        after = page.next;
      } while (after != null);
      return rows;
    });

/// The rows drawn as draft pins: the caller's own drafts, waiting and
/// rejected ones; for an admin also the others' waiting ones.
List<StaffViewpoint> internalPendingRows(
  List<StaffViewpoint> rows, {
  required String uid,
  required bool admin,
}) => [
  for (final r in rows)
    if (r.createdBy == uid
        ? r.status == ViewpointStatus.draft ||
              r.status == ViewpointStatus.submitted ||
              r.status == ViewpointStatus.rejected
        : admin && r.status == ViewpointStatus.submitted)
      r,
];

/// "Nháp · {label}" for a draft or rejected row, "Chờ duyệt" for a waiting one.
List<ScenePin> internalPins(
  List<StaffViewpoint> pending,
  AppLocalizations l, {
  required Color Function(String? zoneId) zoneColor,
}) => [
  for (final r in pending)
    ScenePin(
      id: r.id,
      at: r.point,
      label: r.status == ViewpointStatus.submitted
          ? l.s2907_pendingPin
          : l.s2907_draftPin(staffVpLabel(r)),
      color: zoneColor(r.zoneId),
      style: PinStyle.draft,
    ),
];

/// Items of [uid] that wait for the network for [spotId].
int queuedForSpot(List<QueueItem> items, String spotId) => items
    .where(
      (i) =>
          i.spotId == spotId &&
          i.state != QueueState.needsFix &&
          i.state != QueueState.localOnly,
    )
    .length;

/// The offline pack reaches this far (metres) beyond the spot radius.
const double packMarginM = 300;

const double _dock = 112;
const double _fabBottom = 44;

/// Where the internal map puts the round buttons (above the primary button).
const double internalMapDock = _dock;

/// S29.07-internal: the collector's tools around the customer map: the
/// "Nội bộ" badge, the offline queue strip, the list button and the one
/// primary button "Thêm chỗ đứng". The pins and the title count are part of
/// the map itself (`ViewpointMapScreen`).
class InternalMapLayer extends ConsumerStatefulWidget {
  const InternalMapLayer({super.key, required this.spotId});

  final String spotId;

  /// The side button of the layer sits above the screen's two round buttons.
  static const double listButtonBottom =
      _dock + AppSpace.s6 + 2 * AppSpace.s12 + 2 * AppSpace.s2;

  @override
  ConsumerState<InternalMapLayer> createState() => _InternalMapLayerState();
}

class _InternalMapLayerState extends ConsumerState<InternalMapLayer> {
  String get spotId => widget.spotId;
  var _packAsked = false;

  @override
  void initState() {
    super.initState();
    // Internal mode keeps the tiles of the spot for offline use, once per open.
    ref.listenManual(spotProvider(spotId), (_, next) {
      final spot = next.value;
      if (_packAsked || spot == null) return;
      _packAsked = true;
      unawaited(
        ref
            .read(tilePackStoreProvider)
            .ensurePack(
              spot.id,
              GeoBounds.around(
                MapPoint(lat: spot.lat, lng: spot.lng),
                spot.radiusM + packMarginM,
              ),
            ),
      );
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final uid = ref.watch(authStateProvider).value?.uid;
    final queued = uid == null
        ? 0
        : queuedForSpot(
            ref.watch(queueItemsProvider(uid)).value ?? const [],
            spotId,
          );
    return Stack(
      children: [
        Positioned(
          top: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s3),
              child: DecoratedBox(
                key: const Key('vp-internal-badge'),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpace.s3,
                    vertical: AppSpace.s1,
                  ),
                  child: Text(
                    l.s2907_internal,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (queued > 0)
          Positioned(
            left: AppSpace.s3,
            right: AppSpace.s3,
            bottom: 100,
            child: _QueueStrip(
              count: queued,
              onView: () => context.push('/internal/viewpoints'),
            ),
          ),
        Positioned(
          right: AppSpace.s3,
          bottom: InternalMapLayer.listButtonBottom,
          child: Material(
            color: theme.colorScheme.surface,
            shape: CircleBorder(
              side: BorderSide(color: theme.colorScheme.outline),
            ),
            child: IconButton(
              key: const Key('vp-internal-list'),
              tooltip: l.s2907_myList,
              icon: const AppIcon(AppIcons.listAlt),
              onPressed: () => context.push('/internal/viewpoints'),
            ),
          ),
        ),
        Positioned(
          left: AppSpace.s6,
          right: AppSpace.s6,
          bottom: _fabBottom,
          child: AppButton.primary(
            l.s2907_add,
            key: const Key('vp-internal-add'),
            icon: const AppIcon(AppIcons.addLocationAlt),
            onPressed: () => context.push(
              '/internal/viewpoints/new?spot=${Uri.encodeQueryComponent(spotId)}',
            ),
          ),
        ),
      ],
    );
  }
}

class _QueueStrip extends StatelessWidget {
  const _QueueStrip({required this.count, required this.onView});

  final int count;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return DecoratedBox(
      key: const Key('vp-queue-strip'),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s3,
          vertical: AppSpace.s2,
        ),
        child: Row(
          children: [
            AppIcon(AppIcons.cloudOff, color: theme.colorScheme.tertiary),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    l.s2907_queueTitle(count),
                    style: theme.textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(l.s2907_queueSub, style: theme.textTheme.bodySmall),
                ],
              ),
            ),
            GestureDetector(
              key: const Key('vp-queue-view'),
              behavior: HitTestBehavior.opaque,
              onTap: onView,
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.s2),
                child: Text(
                  l.s2907_queueView,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
