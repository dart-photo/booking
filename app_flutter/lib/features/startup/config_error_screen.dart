import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Shown before the app when the config (`GET /v1/config`, be#65) could not
/// be loaded and no copy is cached: the app cannot run without its banks,
/// limits and areas. "Thử lại" calls [onRetry] once at a time.
class ConfigErrorScreen extends StatefulWidget {
  const ConfigErrorScreen({super.key, required this.onRetry});

  /// Tries the load again; the screen shows the button busy until it ends.
  final Future<void> Function() onRetry;

  @override
  State<ConfigErrorScreen> createState() => _ConfigErrorScreenState();
}

class _ConfigErrorScreenState extends State<ConfigErrorScreen> {
  var _busy = false;

  Future<void> _retry() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await widget.onRetry();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final t = Theme.of(context).textTheme;
    return BrandBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.s6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l.configErrorTitle,
                    style: t.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpace.s2),
                  Text(
                    l.configErrorBody,
                    style: t.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppSpace.s5),
                  AppButton.primary(
                    l.configErrorRetry,
                    key: const Key('config-retry'),
                    loading: _busy,
                    onPressed: _retry,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The app shell around [ConfigErrorScreen]: theme and Vietnamese strings,
/// since it runs before the router and providers exist.
class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key, required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (c) => c.l10n.appName,
    theme: buildLightTheme(),
    darkTheme: buildDarkTheme(),
    themeMode: ThemeMode.dark,
    locale: const Locale('vi'),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: appLocalizationsDelegates,
    debugShowCheckedModeBanner: false,
    home: ConfigErrorScreen(onRetry: onRetry),
  );
}
