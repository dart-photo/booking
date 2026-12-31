// lib/core/widgets/verdict_pad.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:photobooking/core/format.dart';
import 'package:photobooking/core/l10n_ext.dart';
import 'package:photobooking/core/theme/app_icons.dart';
import 'package:photobooking/core/theme/tokens.g.dart';
import 'package:photobooking/core/widgets/app_button.dart';
import 'package:photobooking/core/widgets/verdict_icon.dart';
import 'package:photobooking/core/widgets/verdict_throw.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// S05.05 review pad (mock `.vpad`): two buttons, tomato and brick. One side
/// at a time: a tap on the empty or other side selects it at ×1, each further
/// tap on the selected side adds one hit, with no limit (the review stores at
/// most [kVerdictHitsMax], where the level is full). [kind] is null exactly when [hits] is 0.
///
/// Each side is a slider for screen readers ("Ném cà chua, 3 lần") with
/// increase and decrease actions; decrease at 1 clears the side. Every hit
/// bounces the icon once and, inside a [VerdictThrowArea], throws the tomato
/// or the brick at its target; nothing loops. [compact] is the one-row
/// variant of the studio block (mock `.vpad.cp`).
class VerdictPad extends StatelessWidget {
  const VerdictPad({
    super.key,
    required this.kind,
    required this.hits,
    required this.onChanged,
    this.compact = false,
    this.enabled = true,
    this.subject,
  });

  final VerdictKind? kind;
  final int hits;
  final void Function(VerdictKind? kind, int hits) onChanged;
  final bool compact;
  final bool enabled;

  /// Who the pad is about when a screen has two ("thợ", "studio" on a
  /// studio booking's S05.05): the sides then read "Ném cà chua cho thợ, 8
  /// lần". Null keeps "Ném cà chua, 8 lần".
  final String? subject;

  /// True when the tap counted as a hit.
  bool _tap(VerdictKind side) {
    if (!enabled) return false;
    if (kind == side) {
      final next = hits + 1;
      next == kVerdictHitsMax
          ? HapticFeedback.heavyImpact()
          : HapticFeedback.lightImpact();
      onChanged(side, next);
    } else {
      HapticFeedback.lightImpact();
      onChanged(side, 1); // switch side: back to 1, no confirm
    }
    return true;
  }

  void _decrease(VerdictKind side) {
    if (!enabled || kind != side) return;
    onChanged(hits <= 1 ? null : side, hits <= 1 ? 0 : hits - 1);
  }

  @override
  Widget build(BuildContext context) {
    Widget button(VerdictKind side) => Expanded(
      child: _VerdictButton(
        key: Key('verdict-${side.name}'),
        side: side,
        hits: kind == side ? hits : 0,
        compact: compact,
        enabled: enabled,
        subject: subject,
        onTap: () => _tap(side),
        onDecrease: () => _decrease(side),
      ),
    );
    return Semantics(
      container: true,
      label: context.l10n.reviewPadLabel,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          button(VerdictKind.tomato),
          SizedBox(width: compact ? 8 : AppSpace.s2h),
          button(VerdictKind.brick),
        ],
      ),
    );
  }
}

class _VerdictButton extends StatefulWidget {
  const _VerdictButton({
    super.key,
    required this.side,
    required this.hits,
    required this.compact,
    required this.enabled,
    required this.subject,
    required this.onTap,
    required this.onDecrease,
  });

  final VerdictKind side;
  final String? subject;

  /// 0 when this side is not the selected one.
  final int hits;
  final bool compact;
  final bool enabled;
  final bool Function() onTap;
  final VoidCallback onDecrease;

  @override
  State<_VerdictButton> createState() => _VerdictButtonState();
}

class _VerdictButtonState extends State<_VerdictButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _bounce = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.16,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.16,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 60,
    ),
  ]).animate(_bounce);

  @override
  void didUpdateWidget(_VerdictButton old) {
    super.didUpdateWidget(old);
    // One run per change of this side's count; settles at 1. Not on a
    // decrease or a reset to 0.
    if (widget.hits > old.hits && !MediaQuery.disableAnimationsOf(context)) {
      _bounce.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _bounce.dispose();
    super.dispose();
  }

  void _tap() {
    if (widget.onTap()) {
      VerdictThrowArea.maybeOf(context)?.throwAt(widget.side, _throwOrigin());
    }
  }

  /// Where the thrown object leaves from: the icon.
  Offset _throwOrigin() {
    final box = context.findRenderObject()! as RenderBox;
    return box.localToGlobal(
      widget.compact
          ? Offset(21, box.size.height / 2)
          : Offset(box.size.width / 2, 42),
    );
  }

  void _press(bool down) {
    if (_pressed != down) setState(() => _pressed = down);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final side = widget.side;
    final enabled = widget.enabled;
    final pressed = _pressed && enabled;
    final selected = widget.hits > 0;
    final tomato = side == VerdictKind.tomato;
    final sideColor = verdictColor(context, side);
    final ink = dark ? AppColorsDark.foreground : AppColors.foreground;
    final compact = widget.compact;
    final radius = compact ? AppRadius.xl : AppRadius.card;
    final tint = tomato ? 0.14 : 0.16;
    final fill = selected || pressed
        ? sideColor.withValues(alpha: pressed ? tint + 0.1 : tint)
        : (dark ? AppColorsDark.glass : AppColors.glass);
    final border = selected || pressed
        ? sideColor
        : (dark ? AppColorsDark.borderStrong : AppColors.borderStrong);
    final label = Text(
      tomato ? l.reviewTomato : (compact ? l.reviewBrickShort : l.reviewBrick),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: compact ? 11.5 : 12.5,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    );
    final hit = selected
        ? DecoratedBox(
            decoration: BoxDecoration(
              color: sideColor,
              borderRadius: BorderRadius.circular(AppRadius.full),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              child: Text(
                l.reviewHits(widget.hits),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: dark
                      ? AppColorsDark.background
                      : AppColors.foregroundInverse,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          )
        : null;
    final icon = ScaleTransition(
      scale: _scale,
      child: VerdictIcon(
        side,
        size: compact ? 24 : 56,
        art: compact ? VerdictArt.object : VerdictArt.mascot,
      ),
    );
    final Widget content = compact
        ? Row(
            children: [
              icon,
              const SizedBox(width: 5),
              Expanded(child: label),
              ?hit,
            ],
          )
        : Stack(
            clipBehavior: Clip.none,
            children: [
              SizedBox(
                width: double.infinity,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [icon, const SizedBox(height: 4), label],
                ),
              ),
              if (hit != null) ...[
                PositionedDirectional(
                  top: -6,
                  start: 1,
                  child: AppIcon(
                    AppIcons.checkCircle,
                    size: 18,
                    color: sideColor,
                  ),
                ),
                PositionedDirectional(top: -6, end: 0, child: hit),
              ],
            ],
          );
    return Semantics(
      container: true,
      slider: true,
      enabled: enabled,
      label: switch ((tomato, widget.subject)) {
        (true, null) => l.reviewA11yTomato(widget.hits),
        (false, null) => l.reviewA11yBrick(widget.hits),
        (true, final who?) => l.reviewA11yTomatoFor(who, widget.hits),
        (false, final who?) => l.reviewA11yBrickFor(who, widget.hits),
      },
      onTap: enabled ? _tap : null,
      onIncrease: enabled ? _tap : null,
      onDecrease: enabled ? widget.onDecrease : null,
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _press(true) : null,
          onTapUp: enabled ? (_) => _press(false) : null,
          onTapCancel: enabled ? () => _press(false) : null,
          onTap: enabled ? _tap : null,
          child: AnimatedScale(
            scale: pressed && !MediaQuery.disableAnimationsOf(context)
                ? 0.96
                : 1,
            duration: const Duration(milliseconds: 100),
            child: Opacity(
              opacity: enabled ? 1 : 0.45,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSpace.s12),
                child: CustomPaint(
                  painter: _FramePainter(
                    fill: fill,
                    border: border,
                    width: selected ? 2 : 1,
                    radius: radius,
                    dashed: !enabled,
                  ),
                  child: Padding(
                    // 1 dp of these is the border, drawn inside the frame.
                    padding: compact
                        ? const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 9,
                          )
                        : const EdgeInsets.fromLTRB(9, 15, 9, 11),
                    child: compact
                        ? Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: content,
                          )
                        : content,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The frame of a pad button. Drawn inside the bounds, so a thicker border
/// moves nothing; [dashed] marks a locked button without relying on colour.
class _FramePainter extends CustomPainter {
  const _FramePainter({
    required this.fill,
    required this.border,
    required this.width,
    required this.radius,
    required this.dashed,
  });

  final Color fill;
  final Color border;
  final double width;
  final double radius;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final frame = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    canvas.drawRRect(frame, Paint()..color = fill);
    final line = Path()..addRRect(frame.deflate(width / 2));
    final pen = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = width;
    if (!dashed) {
      canvas.drawPath(line, pen);
      return;
    }
    for (final m in line.computeMetrics()) {
      for (var at = 0.0; at < m.length; at += 8) {
        canvas.drawPath(m.extractPath(at, at + 4), pen);
      }
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) =>
      fill != old.fill ||
      border != old.border ||
      width != old.width ||
      radius != old.radius ||
      dashed != old.dashed;
}

/// The level word for [hits] on [kind]: 1–2, 3–5, 6–9, 10 (mock S05.05).
String verdictLevelLabel(AppLocalizations l, VerdictKind kind, int hits) {
  final band = hits <= 2 ? 1 : (hits <= 5 ? 2 : (hits <= 9 ? 3 : 4));
  return switch ((kind, band)) {
    (VerdictKind.tomato, 1) => l.reviewTomatoLevel1,
    (VerdictKind.tomato, 2) => l.reviewTomatoLevel2,
    (VerdictKind.tomato, 3) => l.reviewTomatoLevel3,
    (VerdictKind.tomato, _) => l.reviewTomatoLevel4,
    (VerdictKind.brick, 1) => l.reviewBrickLevel1,
    (VerdictKind.brick, 2) => l.reviewBrickLevel2,
    (VerdictKind.brick, 3) => l.reviewBrickLevel3,
    (VerdictKind.brick, _) => l.reviewBrickLevel4,
  };
}

/// Under the pad once a side is picked (mock `.vlvl`): the level [label]
/// (see [verdictLevelLabel]), "Làm lại", a track as wide as the server
/// intensity of [hits] in the side colour, and the tap hint.
class VerdictLevel extends StatelessWidget {
  const VerdictLevel({
    super.key,
    required this.kind,
    required this.hits,
    required this.label,
    required this.onReset,
    this.showHint = true,
  });

  final VerdictKind kind;
  final int hits;
  final String label;
  final VoidCallback onReset;

  /// The tap hint under the track; the brick frame of S05.05 leaves it out.
  final bool showHint;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = dark
        ? AppColorsDark.foregroundMuted
        : AppColors.foregroundMuted;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            AppButton.text(
              l.reviewReset,
              onPressed: onReset,
              size: AppButtonSize.xsmall,
            ),
          ],
        ),
        const SizedBox(height: 5),
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.full),
            child: SizedBox(
              key: const Key('verdict-track'),
              height: 6,
              child: ColoredBox(
                color: dark ? AppColorsDark.border : AppColors.border,
                child: FractionallySizedBox(
                  key: const Key('verdict-track-fill'),
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: verdictIntensity(hits),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: verdictColor(context, kind),
                      borderRadius: BorderRadius.circular(AppRadius.full),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (showHint) ...[
          const SizedBox(height: 5),
          Text(l.reviewTapMore, style: TextStyle(fontSize: 10.5, color: muted)),
        ],
      ],
    );
  }
}
