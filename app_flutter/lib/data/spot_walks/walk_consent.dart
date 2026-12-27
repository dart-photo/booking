// lib/data/spot_walks/walk_consent.dart
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';

/// The text the user agreed to. Change it when the consent screen changes
/// its meaning: everybody is asked again.
const walkConsentVersion = '2026-12-27';

/// Whether the user lets the maps keep the walk they make.
enum WalkConsent {
  /// Never asked, or asked about an older text.
  unknown,
  granted,
  denied,
}

String walkConsentKey(String uid) => 'walkConsent.$uid';

/// The answer of a uid on this phone.
final walkConsentProvider =
    NotifierProvider.family<WalkConsentController, WalkConsent, String>(
      WalkConsentController.new,
    );

class WalkConsentController extends Notifier<WalkConsent> {
  WalkConsentController(this.uid);

  final String uid;

  @override
  WalkConsent build() {
    final raw = ref
        .watch(sharedPreferencesProvider)
        .getString(walkConsentKey(uid));
    if (raw == null) return WalkConsent.unknown;
    try {
      return switch (jsonDecode(raw)) {
        {'version': walkConsentVersion, 'granted': final bool granted} => _of(
          granted,
        ),
        _ => WalkConsent.unknown,
      };
    } on FormatException {
      return WalkConsent.unknown;
    }
  }

  /// Takes effect at once; `synced` false marks it for the server.
  Future<void> set(bool granted) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final at = ref.read(clockProvider)();
    state = _of(granted);
    await prefs.setString(
      walkConsentKey(uid),
      jsonEncode({
        'version': walkConsentVersion,
        'granted': granted,
        'at': at.toUtc().toIso8601String(),
        'synced': false,
      }),
    );
  }

  static WalkConsent _of(bool granted) =>
      granted ? WalkConsent.granted : WalkConsent.denied;
}
