// lib/core/widgets/verdict_icon.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:photobooking/core/theme/tokens.g.dart';

/// The two sides of a review. Core cannot import `lib/data`, so features map
/// their own `Verdict` to this one.
enum VerdictKind { tomato, brick }

/// How [VerdictIcon] draws a side.
enum VerdictArt {
  /// For text lines: the tomato outline tinted with the token colour. The
  /// brick has no outline, so it is the same as [object].
  line,

  /// The tomato or the brick itself in its own colours: the compact pad, the
  /// badge and the thing that flies in a throw.
  object,

  /// The mascot holding the object, smiling with a tomato and frowning with
  /// a brick: the regular pad. Unreadable under about 40 dp.
  mascot,
}

/// The token colour of [kind] on the current theme (tomato and brick are
/// exempt from the 60-30-10 split: icon, level track, badge and ratio bar).
Color verdictColor(BuildContext context, VerdictKind kind) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return switch (kind) {
    VerdictKind.tomato => dark ? AppColorsDark.tomato : AppColors.tomato,
    VerdictKind.brick => dark ? AppColorsDark.brick : AppColors.brick,
  };
}

/// The picture of a review side (mock `#i-tomato`, `#i-tomato-full`,
/// `#i-brick`, `#i-m-tomato`, `#i-m-brick`), see [VerdictArt]. [color] tints
/// the tomato outline only; the other pictures keep their own colours.
/// Decorative: callers put the spoken text on the surrounding widget.
class VerdictIcon extends StatelessWidget {
  const VerdictIcon(
    this.kind, {
    super.key,
    this.size = 16,
    this.color,
    this.art = VerdictArt.line,
  });

  final VerdictKind kind;
  final double size;
  final Color? color;
  final VerdictArt art;

  static String _asset(VerdictKind kind, VerdictArt art) => switch ((
    kind,
    art,
  )) {
    (VerdictKind.tomato, VerdictArt.line) => 'assets/icons/tomato.svg',
    (VerdictKind.tomato, VerdictArt.object) => 'assets/icons/tomato_full.svg',
    (VerdictKind.tomato, VerdictArt.mascot) => 'assets/icons/mascot_tomato.svg',
    (VerdictKind.brick, VerdictArt.mascot) => 'assets/icons/mascot_brick.svg',
    (VerdictKind.brick, _) => 'assets/icons/brick.svg',
  };

  @override
  Widget build(BuildContext context) {
    final tinted = kind == VerdictKind.tomato && art == VerdictArt.line;
    return ExcludeSemantics(
      child: SvgPicture.asset(
        _asset(kind, art),
        width: size,
        height: size,
        colorFilter: tinted
            ? ColorFilter.mode(
                color ?? verdictColor(context, kind),
                BlendMode.srcIn,
              )
            : null,
      ),
    );
  }
}
