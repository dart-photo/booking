import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Keeps what is on screen out of screenshots, recordings and the app
/// switcher while someone holds it. Android blocks all three; iOS has no
/// public way to block a screenshot, so there the content is only covered
/// while the app is not active.
abstract interface class SecureScreen {
  /// Every [acquire] needs one [release]; the protection ends with the last.
  Future<void> acquire();
  Future<void> release();
}

/// Counts the holders, so going from one protected screen to the next never
/// switches the protection off in between.
class PlatformSecureScreen implements SecureScreen {
  static const channel = MethodChannel('photobooking/secure_screen');

  int _holders = 0;

  @override
  Future<void> acquire() async {
    if (++_holders == 1) await _set(true);
  }

  @override
  Future<void> release() async {
    assert(_holders > 0, 'release without acquire');
    if (--_holders == 0) await _set(false);
  }

  Future<void> _set(bool secure) async {
    try {
      await channel.invokeMethod<void>('setSecure', secure);
    } on MissingPluginException {
      // No handler on this platform (desktop, tests).
    }
  }
}

final secureScreenProvider = Provider<SecureScreen>(
  (ref) => PlatformSecureScreen(),
);
