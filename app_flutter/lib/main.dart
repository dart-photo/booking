import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/app/app.dart';
import 'package:photobooking/app/router.dart';
import 'package:photobooking/app/spot_walk_host.dart';
import 'package:photobooking/app/viewpoint_sync_host.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/app_check/app_check_activation.dart';
import 'package:photobooking/data/backend/backend_config.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/config/config_providers.dart';
import 'package:photobooking/data/config/config_repository.dart';
import 'package:photobooking/data/config/http_config_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/passes/pass_providers.dart';
import 'package:photobooking/data/push/push_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/instant_work/presence_tracker.dart';
import 'package:photobooking/features/notifications/push_open_handler.dart';
import 'package:photobooking/features/startup/config_error_screen.dart';
import 'package:photobooking/features/settings/button_style_controller.dart';
import 'package:photobooking/features/settings/show_screen_codes_controller.dart';
import 'package:photobooking/features/settings/theme_mode_controller.dart';
import 'package:photobooking/firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Fails at startup, with the reason, when BASE_URL or BACKEND is wrong.
  final backend = BackendConfig.fromEnvironment();
  final (_, prefs, supportDir) = await (
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    SharedPreferences.getInstance(),
    getApplicationSupportDirectory(),
  ).wait;
  final emulators = emulatorConfigFromEnvironment();
  await _activateAppCheck(debug: kDebugMode || emulators != null);
  if (emulators != null) await _connectEmulators(emulators);
  final configRepo = HttpConfigRepository(
    uriFor: (path) => apiUri(backend.baseUrl, path),
    prefs: prefs,
  );
  await _loadConfig(configRepo);
  runApp(
    ProviderScope(
      overrides: [
        backendConfigProvider.overrideWithValue(backend),
        configRepositoryProvider.overrideWithValue(configRepo),
        sharedPreferencesProvider.overrideWithValue(prefs),
        appSupportDirProvider.overrideWithValue(supportDir),
      ],
      child: const _Root(),
    ),
  );
}

/// Sets `AppConfig.current` before the app starts (be#65): the cached copy,
/// else the server's. With neither, shows [ConfigErrorApp] until a retry
/// succeeds; the app cannot run without its banks, limits and areas.
Future<void> _loadConfig(ConfigRepository repo) async {
  try {
    await bootstrapConfig(repo);
    return;
  } on ConfigLoadException catch (e) {
    debugPrint('config: $e');
  }
  final loaded = Completer<void>();
  runApp(
    ConfigErrorApp(
      onRetry: () async {
        try {
          await bootstrapConfig(repo);
          if (!loaded.isCompleted) loaded.complete();
        } on ConfigLoadException catch (e) {
          debugPrint('config: $e');
        }
      },
    ),
  );
  await loaded.future;
}

/// be#27: App Check tokens go with every API call. A failure here is logged
/// only; the app starts and sends requests without the token (G8).
Future<void> _activateAppCheck({required bool debug}) async {
  const debugToken = String.fromEnvironment('APP_CHECK_DEBUG_TOKEN');
  try {
    await activateAppCheck(
      debug: debug,
      debugToken: debugToken.isEmpty ? null : debugToken,
    );
  } catch (e) {
    debugPrint('App Check: activation failed ($e)');
  }
}

/// Debug builds started with `--dart-define=USE_EMULATORS=true` sign in
/// against the local Firebase Auth emulator (booking-be `docker/auth-emulator`)
/// instead of the cloud project. Runs before any other Firebase Auth call. The
/// host is already resolved for the device, so the SDK's own localhost mapping
/// is turned off.
Future<void> _connectEmulators(EmulatorConfig e) async {
  await FirebaseAuth.instance.useAuthEmulator(
    e.host,
    e.authPort,
    automaticHostMapping: false,
  );
  debugPrint('Firebase: using the Auth emulator at ${e.host}');
}

class _Root extends ConsumerWidget {
  const _Root();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Keeps this install's push token registered while signed in and allowed.
    ref.watch(pushRegistrationProvider);
    // be#24: cached pass codes never outlive the account that read them.
    ref.watch(passCacheGuardProvider);
    // A tap on a push opens its target (marks the inbox row read first).
    ref.watch(pushOpenHandlerProvider);
    // be#193: follows an online photographer's position on every screen; only
    // kept alive here (a rebuild per fix would be waste).
    ref.listen(presenceTrackerProvider, (_, _) {});
    return ViewpointSyncHost(
      child: SpotWalkHost(
        child: MyApp(
          router: router,
          theme: buildLightTheme(),
          darkTheme: buildDarkTheme(),
          themeMode: ref.watch(themeModeProvider),
          ctaAvatar: ref.watch(ctaAvatarProvider),
          showScreenCodes: kDebugMode && ref.watch(showScreenCodesProvider),
        ),
      ),
    );
  }
}
