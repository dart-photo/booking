// lib/features/viewpoints/internal/spot_picker_step.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';

/// The spots for step 0: matching [q] (all when empty), nearest to
/// ([lat], [lng]) first when the device position is known.
final captureSpotSearchProvider = FutureProvider.autoDispose
    .family<List<StaffSpotHit>, ({String q, double? lat, double? lng})>((
      ref,
      key,
    ) async {
      final near = key.lat == null || key.lng == null
          ? null
          : MapPoint(lat: key.lat!, lng: key.lng!);
      final hits = await ref
          .watch(staffViewpointsRepositoryProvider)
          .searchSpots(q: key.q.isEmpty ? null : key.q, near: near);
      double? d(StaffSpotHit h) =>
          h.distanceM ?? (near == null ? null : distanceM(near, h.point));
      final sorted = [...hits];
      // Stable: spots without a distance keep the server's order, last.
      sorted.sort((a, b) {
        final x = d(a), y = d(b);
        if (x == null || y == null) return x == null ? (y == null ? 0 : 1) : -1;
        return x.compareTo(y);
      });
      return sorted;
    });

/// S29.09 step 0, "Chọn điểm chụp": the collector opened the capture outside
/// a spot. The first row is the spot nearest to the GPS position.
class SpotPickerStep extends ConsumerStatefulWidget {
  const SpotPickerStep({super.key, required this.near, required this.onPick});

  /// The device position, when there is one.
  final MapPoint? near;
  final ValueChanged<StaffSpotHit> onPick;

  @override
  ConsumerState<SpotPickerStep> createState() => _SpotPickerStepState();
}

class _SpotPickerStepState extends ConsumerState<SpotPickerStep> {
  static const _typingPause = Duration(milliseconds: 300);

  final _field = TextEditingController();
  Timer? _pause;
  var _q = '';

  @override
  void dispose() {
    _pause?.cancel();
    _field.dispose();
    super.dispose();
  }

  void _typed(String v) {
    _pause?.cancel();
    _pause = Timer(_typingPause, () {
      if (mounted) setState(() => _q = v.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    // About 100 m: a drifting fix does not search again every second.
    double? round(double? v) => v == null ? null : (v * 1000).round() / 1000;
    final hits = ref.watch(
      captureSpotSearchProvider((
        q: _q,
        lat: round(widget.near?.lat),
        lng: round(widget.near?.lng),
      )),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            AppSpace.s2,
            AppSpace.s4,
            AppSpace.s2,
          ),
          child: Text(l.s2909_pickSpot, style: theme.textTheme.titleMedium),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          child: TextField(
            key: const Key('spot-search'),
            controller: _field,
            onChanged: _typed,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l.s2909_searchSpot,
              prefixIcon: const AppIcon(AppIcons.search),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s2),
        Expanded(
          child: AsyncView<List<StaffSpotHit>>(
            value: hits,
            onRetry: () => ref.invalidate(captureSpotSearchProvider),
            data: (context, list) => ListView.builder(
              padding: const EdgeInsets.all(AppSpace.s4),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final h = list[i];
                final near = widget.near;
                final d =
                    h.distanceM ??
                    (near == null ? null : distanceM(near, h.point));
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpace.s2),
                  child: AppOptionTile(
                    key: Key('spot-${h.id}'),
                    label: h.name,
                    description: d == null
                        ? h.city
                        : '${h.city} · ${formatMeters(d.round())}',
                    selected: false,
                    onTap: () => widget.onPick(h),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
