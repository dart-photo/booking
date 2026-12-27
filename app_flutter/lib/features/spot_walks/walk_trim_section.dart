// lib/features/spot_walks/walk_trim_section.dart
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/features/spot_walks/walk_copy.dart';
import 'package:photobooking/features/spot_walks/walk_review_controller.dart';

/// "Sửa đoạn gửi" (S29.15-trim), closed at first: cuts metres off both ends
/// of the walk by dragging, with a button, or with a screen reader.
class WalkTrimSection extends StatefulWidget {
  const WalkTrimSection({
    super.key,
    required this.totalM,
    required this.keptM,
    required this.headM,
    required this.tailM,
    required this.tooShort,
    required this.onHead,
    required this.onTail,
  });

  final double totalM;

  /// What is left, as it is sent.
  final double keptM;
  final double headM;
  final double tailM;
  final bool tooShort;
  final ValueChanged<double> onHead;
  final ValueChanged<double> onTail;

  @override
  State<WalkTrimSection> createState() => _WalkTrimSectionState();
}

class _WalkTrimSectionState extends State<WalkTrimSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final w = widget;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: _open,
          child: InkWell(
            key: const Key('walk-trim-toggle'),
            onTap: () => setState(() => _open = !_open),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSpace.s12),
              child: Row(
                children: [
                  const AppIcon(AppIcons.cut, size: 18),
                  const SizedBox(width: AppSpace.s2),
                  Expanded(
                    child: Text(
                      l.s2915_trim,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(walkLength(w.keptM), style: theme.textTheme.bodySmall),
                  const SizedBox(width: AppSpace.s1),
                  AppIcon(
                    _open ? AppIcons.expandLess : AppIcons.expandMore,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (_open) ...[
          _TrimBar(
            totalM: w.totalM,
            headM: w.headM,
            tailM: w.tailM,
            onHead: w.onHead,
            onTail: w.onTail,
          ),
          _StepRow(
            id: 'head',
            text: l.s2915_trimHead(walkLength(w.headM)),
            less: l.s2915_trimHeadLess,
            more: l.s2915_trimHeadMore,
            value: w.headM,
            max: w.totalM - w.tailM,
            onChanged: w.onHead,
          ),
          _StepRow(
            id: 'tail',
            text: l.s2915_trimTail(walkLength(w.tailM)),
            less: l.s2915_trimTailLess,
            more: l.s2915_trimTailMore,
            value: w.tailM,
            max: w.totalM - w.headM,
            onChanged: w.onTail,
          ),
          Text(l.s2915_trimNote, style: theme.textTheme.bodySmall),
        ],
        // Also while closed: a saved cut may leave too little.
        if (w.tooShort)
          Semantics(
            liveRegion: true,
            child: Text(
              l.s2915_tooShort,
              key: const Key('walk-too-short'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ),
      ],
    );
  }
}

/// `Bỏ 210 m đầu` with a button for 10 m less and one for 10 m more.
class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.id,
    required this.text,
    required this.less,
    required this.more,
    required this.value,
    required this.max,
    required this.onChanged,
  });

  final String id;
  final String text;
  final String less;
  final String more;
  final double value;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
      IconButton(
        key: Key('walk-trim-$id-less'),
        tooltip: less,
        icon: const AppIcon(AppIcons.remove),
        onPressed: value <= 0 ? null : () => onChanged(value - walkTrimStepM),
      ),
      IconButton(
        key: Key('walk-trim-$id-more'),
        tooltip: more,
        icon: const AppIcon(AppIcons.add),
        onPressed: value >= max ? null : () => onChanged(value + walkTrimStepM),
      ),
    ],
  );
}

/// The walk as a bar with a round handle at each end of what is sent (mock
/// `.wtrim`).
class _TrimBar extends StatefulWidget {
  const _TrimBar({
    required this.totalM,
    required this.headM,
    required this.tailM,
    required this.onHead,
    required this.onTail,
  });

  final double totalM;
  final double headM;
  final double tailM;
  final ValueChanged<double> onHead;
  final ValueChanged<double> onTail;

  @override
  State<_TrimBar> createState() => _TrimBarState();
}

class _TrimBarState extends State<_TrimBar> {
  static const double _touch = AppSpace.s12;
  static const double _dot = 28;
  static const double _line = 6;

  /// Where the finger has dragged the cut to.
  double _drag = 0;

  Widget _handle(
    BuildContext context,
    double metresPerDp, {
    required bool head,
  }) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final value = head ? widget.headM : widget.tailM;
    final max = widget.totalM - (head ? widget.tailM : widget.headM);
    final change = head ? widget.onHead : widget.onTail;
    String text(double m) {
      final length = walkLength(m.clamp(0, max).toDouble());
      return head ? l.s2915_trimHead(length) : l.s2915_trimTail(length);
    }

    final more = value + walkTrimStepM;
    final less = value - walkTrimStepM;
    return Semantics(
      container: true,
      slider: true,
      label: head ? l.s2915_trimStart : l.s2915_trimEnd,
      value: text(value),
      increasedValue: text(more),
      decreasedValue: text(less),
      onIncrease: value < max ? () => change(more) : null,
      onDecrease: value > 0 ? () => change(less) : null,
      child: GestureDetector(
        key: Key(head ? 'walk-trim-start' : 'walk-trim-end'),
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onHorizontalDragStart: (_) => _drag = value,
        onHorizontalDragUpdate: (d) {
          _drag += (head ? d.delta.dx : -d.delta.dx) * metresPerDp;
          change(_drag);
        },
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: scheme.surface,
              border: Border.all(color: scheme.primary, width: 3),
            ),
            child: const SizedBox.square(dimension: _dot),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: _touch,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = box.maxWidth - _touch;
          final total = widget.totalM;
          final from = width * widget.headM / total;
          final to = width * (total - widget.tailM) / total;
          final start = Positioned(
            left: from,
            top: 0,
            width: _touch,
            height: _touch,
            child: _handle(context, total / width, head: true),
          );
          final end = Positioned(
            left: to,
            top: 0,
            width: _touch,
            height: _touch,
            child: _handle(context, total / width, head: false),
          );
          Widget line(double left, double w, Color color) => Positioned(
            left: left + _touch / 2,
            width: w,
            top: (_touch - _line) / 2,
            height: _line,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(AppRadius.full),
              ),
            ),
          );
          return Stack(
            children: [
              line(0, width, scheme.outlineVariant),
              line(from, to - from, scheme.primary),
              // On top of each other at an edge, the one that can still move
              // is above.
              if (from > width / 2) ...[end, start] else ...[start, end],
            ],
          );
        },
      ),
    );
  }
}
