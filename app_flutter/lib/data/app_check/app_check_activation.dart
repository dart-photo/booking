// lib/data/app_check/app_check_activation.dart
import 'package:firebase_app_check/firebase_app_check.dart';

/// Activates Firebase App Check (be#27); call after `Firebase.initializeApp`.
///
/// Release builds attest with Play Integrity (Android) and App Attest, falling
/// back to DeviceCheck (iOS). With [debug] (debug builds, or
/// `USE_EMULATORS`) the debug providers are used; [debugToken]
/// (`--dart-define=APP_CHECK_DEBUG_TOKEN`) is a token already registered in
/// the Firebase console, otherwise the SDK prints a new one to register.
Future<void> activateAppCheck({required bool debug, String? debugToken}) async {
  final appCheck = FirebaseAppCheck.instance;
  await appCheck.activate(
    providerAndroid: debug
        ? AndroidDebugProvider(debugToken: debugToken)
        : const AndroidPlayIntegrityProvider(),
    providerApple: debug
        ? AppleDebugProvider(debugToken: debugToken)
        : const AppleAppAttestWithDeviceCheckFallbackProvider(),
  );
  await appCheck.setTokenAutoRefreshEnabled(true);
}
