import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/theme/tokens.g.dart';

/// Main action: brand orange (#FFAD33 → #FF9900) with forest-green text
/// ([AppColors.ctaForeground], 6.6:1 on #FF9900); white on orange is only 2.1:1.
const ctaGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [AppColors.ctaStart, AppColors.ctaEnd],
);

/// The light canvas uses the same orange gradient, so the main action looks
/// the same in both themes.
const ctaGradientLight = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.ctaLightStart, AppColors.ctaLightEnd],
);

LinearGradient ctaGradientFor(Brightness brightness) =>
    brightness == Brightness.dark ? ctaGradient : ctaGradientLight;

/// The viewer's avatar when they chose "avatar" as the main-button style;
/// null means the plain theme gradient. Set once above the router.
class CtaAvatarScope extends InheritedWidget {
  const CtaAvatarScope({super.key, required this.avatar, required super.child});

  final ImageProvider? avatar;

  static ImageProvider? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CtaAvatarScope>()?.avatar;

  @override
  bool updateShouldNotify(CtaAvatarScope old) => avatar != old.avatar;
}

/// Fill behind a main action: the theme gradient, or the blurred avatar
/// tinted with that gradient.
///
/// The avatar is lifted into the 85-100% brightness range, then multiplied by
/// the gradient. The darkest result is 85% of #FF9900 (#D98200), where the
/// forest-green text still has 4.8:1, whatever the photo looks like. While the photo loads or fails, the
/// gradient underneath shows.
class CtaSurface extends StatelessWidget {
  const CtaSurface({
    super.key,
    required this.child,
    required this.borderRadius,
  });

  final Widget child;
  final BorderRadius borderRadius;

  // out = 0.85 + 0.15 * in, per channel.
  static const _lift = ColorFilter.matrix(<double>[
    0.15, 0, 0, 0, 216.75, //
    0, 0.15, 0, 0, 216.75,
    0, 0, 0.15, 0, 216.75,
    0, 0, 0, 1, 0,
  ]);

  @override
  Widget build(BuildContext context) {
    final gradient = ctaGradientFor(Theme.of(context).brightness);
    final avatar = CtaAvatarScope.of(context);
    final base = DecoratedBox(
      decoration: BoxDecoration(gradient: gradient, borderRadius: borderRadius),
      child: avatar == null ? child : null,
    );
    if (avatar == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: borderRadius,
        ),
        child: child,
      );
    }
    return ClipRRect(
      borderRadius: borderRadius,
      child: Stack(
        children: [
          Positioned.fill(child: base),
          Positioned.fill(
            child: ExcludeSemantics(
              child: RepaintBoundary(
                child: ShaderMask(
                  blendMode: BlendMode.modulate,
                  shaderCallback: gradient.createShader,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(
                      sigmaX: 12,
                      sigmaY: 12,
                      tileMode: TileMode.mirror,
                    ),
                    child: ColorFiltered(
                      colorFilter: _lift,
                      child: Image(
                        image: avatar,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
