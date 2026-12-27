// lib/features/spot_walks/walk_map.dart
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';
import 'package:photobooking/features/spot_walks/walk_copy.dart';
import 'package:photobooking/features/viewpoints/app_map.dart';

/// A walk on a still map: what is sent as a line from a green to an accent
/// dot, and what [headM] and [tailM] cut off its ends dashed.
class WalkMap extends StatelessWidget {
  const WalkMap({
    super.key,
    required this.track,
    this.headM = 0,
    this.tailM = 0,
  });

  final WalkTrack track;
  final double headM;
  final double tailM;

  /// Room around the walk.
  static const double _marginM = 40;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? AppColorsDark.accent : AppColors.accent;
    final cut = dark
        ? AppColorsDark.foregroundSecondary
        : AppColors.foregroundSecondary;
    final cum = track.cumulativeM();
    final total = cum.isEmpty ? 0.0 : cum.last;
    final kept = trimWalk(track, headM: headM, tailM: tailM);
    List<SceneLine> lines(String id, WalkTrack t, Color color, bool dashed) => [
      for (final (i, part) in t.segments.indexed)
        if (part.length >= 2)
          SceneLine(id: '$id:$i', points: part, color: color, dashed: dashed),
    ];
    // Both cut parts reach the first point on the other side, so no gap shows.
    final head = track.pick([
      for (var i = 0; i < cum.length; i++)
        if (cum[i] < headM || i > 0 && cum[i - 1] < headM) i,
    ]);
    final tail = track.pick([
      for (var i = 0; i < cum.length; i++)
        if (cum[i] > total - tailM ||
            i + 1 < cum.length && cum[i + 1] > total - tailM)
          i,
    ]);
    return Semantics(
      container: true,
      image: true,
      label: l.s2915_mapLabel(walkLength(kept.lengthM)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        child: AppMap(
          credit: MapCredit.short,
          interactive: false,
          initial: GeoBounds.of(track.points.map((p) => p.at)).padded(_marginM),
          scene: MapScene(
            hillshade: false,
            lines: [
              if (headM > 0) ...lines('head', head, cut, true),
              if (tailM > 0) ...lines('tail', tail, cut, true),
              ...lines('walk', kept, accent, false),
            ],
            pins: [
              if (kept.points.isNotEmpty) ...[
                ScenePin(
                  id: 'start',
                  at: kept.points.first.at,
                  label: '',
                  color: AppColors.success,
                ),
                ScenePin(
                  id: 'end',
                  at: kept.points.last.at,
                  label: '',
                  color: accent,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
