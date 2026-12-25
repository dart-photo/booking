import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/theme/tokens.g.dart';

/// The plain backdrop of every screen after sign-in: one hue, a faint vertical
/// gradient (canvas-top → canvas-bottom), no decoration, so photos and colours in the
/// content stand out (owner, 2026-12-01). The S01 screens use [BrandBackdrop].
class AuroraBackground extends StatelessWidget {
  const AuroraBackground({super.key, this.child});

  /// Content painted above the gradient.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [AppColorsDark.canvasTop, AppColorsDark.canvasBottom]
              : const [AppColors.canvasTop, AppColors.canvasBottom],
        ),
      ),
      child: child == null
          ? const SizedBox.expand()
          : SizedBox.expand(child: child),
    );
  }
}
