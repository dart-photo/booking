// lib/features/viewpoints/elevation_profile_chart.dart
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';

/// S29.08-route elevation profile: the area under the server's samples with
/// the start, highest and end heights under it. Draws nothing when fewer than
/// two samples carry an elevation.
class ElevationProfileChart extends StatelessWidget {
  const ElevationProfileChart({super.key, required this.profile});

  final PathProfile profile;

  static const double height = 64;

  @override
  Widget build(BuildContext context) {
    final heights = [
      for (final s in profile.samples)
        if (s.elevationM != null) s.elevationM!,
    ];
    if (heights.length < 2) return const SizedBox.shrink();
    final l = context.l10n;
    final theme = Theme.of(context);
    final highest = profile.maxM ?? heights.reduce((a, b) => a > b ? a : b);
    final start = formatMeters(heights.first);
    final end = formatMeters(heights.last);
    final max = formatMeters(highest);
    final dark = theme.brightness == Brightness.dark;
    final style = theme.textTheme.labelSmall?.copyWith(
      color: context.mutedForeground,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return Semantics(
      key: const Key('elevation-profile'),
      image: true,
      label: l.s2908_profileLabel(start, max, end),
      child: ExcludeSemantics(
        child: Column(
          children: [
            SizedBox(
              height: height,
              width: double.infinity,
              child: CustomPaint(
                painter: _ProfilePainter(
                  heights: heights,
                  highest: highest.toDouble(),
                  line: dark ? AppColorsDark.accent : AppColors.accent,
                  fill: dark ? AppColorsDark.accentSoft : AppColors.accentSoft,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s1),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(start, style: style),
                Text(l.s2908_highest(max), style: style),
                Text(end, style: style),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfilePainter extends CustomPainter {
  _ProfilePainter({
    required this.heights,
    required this.highest,
    required this.line,
    required this.fill,
  });

  final List<double> heights;
  final double highest;
  final Color line;
  final Color fill;

  static const _pad = 6.0;

  @override
  void paint(Canvas canvas, Size size) {
    var lo = heights.reduce((a, b) => a < b ? a : b);
    var hi = highest > lo ? highest : heights.reduce((a, b) => a > b ? a : b);
    if (hi == lo) {
      lo -= 1;
      hi += 1;
    }
    final n = heights.length;
    Offset at(int i) => Offset(
      size.width * i / (n - 1),
      _pad + (size.height - 2 * _pad) * (1 - (heights[i] - lo) / (hi - lo)),
    );
    final top = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i < n; i++) {
      top.lineTo(at(i).dx, at(i).dy);
    }
    final area = Path.from(top)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = fill);
    canvas.drawPath(
      top,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
    var top1 = 0;
    for (var i = 1; i < n; i++) {
      if (heights[i] > heights[top1]) top1 = i;
    }
    final dot = Paint()..color = line;
    for (final i in {0, top1, n - 1}) {
      canvas.drawCircle(at(i), 3, dot);
    }
  }

  @override
  bool shouldRepaint(_ProfilePainter old) =>
      old.heights != heights ||
      old.highest != highest ||
      old.line != line ||
      old.fill != fill;
}
