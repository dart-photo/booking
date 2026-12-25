import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';

/// Shown while Firebase restores the session and the profile loads.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenCode(
      ScreenCodes.splash,
      child: BrandBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.s6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.appName,
                      style: Theme.of(context).textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: AppSpace.s5),
                    SignatureLoader(semanticsLabel: context.l10n.loadingLabel),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
