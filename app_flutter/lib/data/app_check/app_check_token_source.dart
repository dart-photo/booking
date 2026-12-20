// lib/data/app_check/app_check_token_source.dart
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

/// Port: the Firebase App Check token sent as `x-firebase-appcheck` with every
/// API call (be#27). The API verifies it; the app never blocks on it.
abstract class AppCheckTokenSource {
  /// Null when no token could be obtained; the request is then sent without
  /// the header and the server decides (G8). [forceRefresh] is used once
  /// after a 401.
  Future<String?> token({bool forceRefresh = false});
}

/// The installed app's App Check token. The SDK caches it and refreshes it
/// before expiry, so this is not a network call per request. The Firebase
/// instance is read inside [token], so building this class never touches
/// Firebase (tests that do not override it stay safe).
class FirebaseAppCheckTokenSource implements AppCheckTokenSource {
  FirebaseAppCheckTokenSource({this.appCheck});
  final FirebaseAppCheck? appCheck;

  @override
  Future<String?> token({bool forceRefresh = false}) async {
    try {
      return await (appCheck ?? FirebaseAppCheck.instance).getToken(
        forceRefresh,
      );
    } catch (e) {
      // No Play Services, throttled, attestation failed, not activated…
      if (kDebugMode) debugPrint('App Check: no token ($e)');
      return null;
    }
  }
}

/// No App Check (tests, contract runs).
class NoAppCheckTokenSource implements AppCheckTokenSource {
  const NoAppCheckTokenSource();

  @override
  Future<String?> token({bool forceRefresh = false}) async => null;
}

/// Fixed token, for tests.
class StaticAppCheckTokenSource implements AppCheckTokenSource {
  const StaticAppCheckTokenSource(this.value);
  final String? value;

  @override
  Future<String?> token({bool forceRefresh = false}) async => value;
}
