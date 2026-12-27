// lib/data/spot_walks/walk_consent.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/consent_repository.dart';
import 'package:photobooking/data/spot_walks/http_consent_repository.dart';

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

final consentRepositoryProvider = Provider<ConsentRepository>(
  (ref) => HttpConsentRepository(ref.watch(apiClientProvider)),
);

/// The answer of a uid on this phone. An answer given on another phone is
/// never read back: each phone asks for itself.
final walkConsentProvider =
    NotifierProvider.family<WalkConsentController, WalkConsent, String>(
      WalkConsentController.new,
    );

class WalkConsentController extends Notifier<WalkConsent> {
  WalkConsentController(this.uid);

  final String uid;

  /// One send at a time, so an older answer never lands after a newer one.
  Future<void> _tail = Future.value();

  @override
  WalkConsent build() {
    final answer = _Answer.read(ref.watch(sharedPreferencesProvider), uid);
    return answer == null || answer.version != walkConsentVersion
        ? WalkConsent.unknown
        : _of(answer.granted);
  }

  /// Takes effect at once, without the network; the server hears of it as
  /// soon as it can be reached ([sync]).
  Future<void> set(bool granted) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final at = ref.read(clockProvider)();
    state = _of(granted);
    await _Answer(
      version: walkConsentVersion,
      granted: granted,
      at: at.toUtc(),
      synced: false,
    ).write(prefs, uid);
    unawaited(sync());
  }

  /// Sends the latest answer unless the server has it, also one given to an
  /// older text. True when nothing is left to send. Never throws.
  Future<bool> sync() {
    final run = _tail.then((_) => _send());
    _tail = run;
    return run;
  }

  Future<bool> _send() async {
    if (!ref.mounted) return false;
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      final answer = _Answer.read(prefs, uid);
      if (answer == null || answer.synced) return true;
      // The call carries the token of whoever is signed in.
      if (ref.read(authRepositoryProvider).currentUser?.uid != uid) {
        return false;
      }
      await ref
          .read(consentRepositoryProvider)
          .put(
            granted: answer.granted,
            version: answer.version,
            decidedAt: answer.at,
          );
      // Answered again meanwhile: the server needs that one.
      if (_Answer.read(prefs, uid) != answer) return await _send();
      await answer.asSynced().write(prefs, uid);
      return true;
    } on Object catch (e) {
      debugPrint('walk consent: ${e.runtimeType}');
      return false;
    }
  }

  static WalkConsent _of(bool granted) =>
      granted ? WalkConsent.granted : WalkConsent.denied;
}

/// The stored answer.
@immutable
class _Answer {
  const _Answer({
    required this.version,
    required this.granted,
    required this.at,
    required this.synced,
  });

  /// Null when there is none, or it cannot be read.
  static _Answer? read(SharedPreferences prefs, String uid) {
    final raw = prefs.getString(walkConsentKey(uid));
    if (raw == null) return null;
    try {
      return switch (jsonDecode(raw)) {
        {
              'version': final String version,
              'granted': final bool granted,
              'at': final String at,
            } &&
            final Map<String, Object?> json =>
          _Answer(
            version: version,
            granted: granted,
            at: DateTime.parse(at),
            synced: json['synced'] == true,
          ),
        _ => null,
      };
    } on FormatException {
      return null;
    }
  }

  final String version;
  final bool granted;
  final DateTime at;

  /// The server has it.
  final bool synced;

  _Answer asSynced() =>
      _Answer(version: version, granted: granted, at: at, synced: true);

  Future<void> write(SharedPreferences prefs, String uid) => prefs.setString(
    walkConsentKey(uid),
    jsonEncode({
      'version': version,
      'granted': granted,
      'at': at.toIso8601String(),
      'synced': synced,
    }),
  );

  @override
  bool operator ==(Object other) =>
      other is _Answer &&
      other.version == version &&
      other.granted == granted &&
      other.at == at &&
      other.synced == synced;

  @override
  int get hashCode => Object.hash(version, granted, at, synced);
}
