// lib/data/passes/pass_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/passes/firestore_pass_repository.dart';
import 'package:photobooking/data/passes/http_pass_repository.dart';
import 'package:photobooking/data/passes/pass_repository.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';

final passRepositoryProvider = Provider<PassRepository>(
  (ref) => ref.watch(backendConfigProvider).uses(SelfhostedRepo.booking)
      ? HttpPassRepository(
          ref.watch(apiClientProvider),
          channel: ref.watch(realtimeChannelProvider),
        )
      : FirestorePassRepository(),
);

/// The customer's pass code for S05.02-pass and S11.04-entry, offline too
/// (spec §6.1, Decision 18): every code read is kept in prefs under
/// `pass.{bookingId|regId}`; the cached code is served first and again when
/// the stream fails, so the QR draws without network. A pass the server says
/// is gone clears the cache.
final myPassProvider = StreamProvider.autoDispose.family<String?, PassRef>((
  ref,
  pass,
) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final repo = ref.watch(passRepositoryProvider);
  final source = pass.bookingId != null
      ? repo.watchBookingPass(pass.bookingId!)
      : repo.watchRegistrationPass(pass.eventId!, pass.regId!);
  return cachedPassStream(source, prefs, pass.cacheKey);
});

/// [source] with the prefs cache under [key] (see [myPassProvider]).
Stream<String?> cachedPassStream(
  Stream<String?> source,
  SharedPreferences prefs,
  String key,
) {
  late final StreamController<String?> out;
  StreamSubscription<String?>? sub;
  String? read() {
    try {
      return prefs.getString(key);
    } catch (_) {
      return null;
    }
  }

  out = StreamController<String?>(
    onListen: () {
      final cached = read();
      if (cached != null) out.add(cached);
      sub = source.listen(
        (code) {
          if (code == null) {
            unawaited(prefs.remove(key));
          } else if (code != read()) {
            unawaited(prefs.setString(key, code));
          }
          out.add(code);
        },
        onError: (Object e, StackTrace st) {
          final c = read();
          if (c != null) {
            out.add(c);
          } else {
            out.addError(e, st);
          }
        },
        onDone: out.close,
      );
    },
    onCancel: () => sub?.cancel(),
  );
  return out.stream;
}

/// Prefix of the cached pass codes ([PassRef.cacheKey]).
const passCachePrefix = 'pass.';

/// Uid whose codes are in the cache. Must not start with [passCachePrefix].
const passCacheOwnerKey = 'passCache.owner';

/// Removes every cached pass code.
Future<void> clearPassCache(SharedPreferences prefs) async {
  final keys = prefs
      .getKeys()
      .where((k) => k.startsWith(passCachePrefix))
      .toList();
  for (final k in keys) {
    await prefs.remove(k);
  }
}

/// be#24: cached codes belong to the account that read them. Signed out
/// (null) always clears; another uid than the recorded owner clears and
/// records the new owner.
Future<void> syncPassCacheOwner(SharedPreferences prefs, String? uid) async {
  if (uid == null) {
    await clearPassCache(prefs);
    await prefs.remove(passCacheOwnerKey);
    return;
  }
  if (prefs.getString(passCacheOwnerKey) == uid) return;
  await clearPassCache(prefs);
  await prefs.setString(passCacheOwnerKey, uid);
}

/// Watched by the app root: keeps the pass cache in step with sign-in.
/// Acts only on a resolved auth value, never while auth is loading.
final passCacheGuardProvider = Provider<void>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  ref.listen<AsyncValue<AuthUser?>>(authStateProvider, (_, next) {
    if (next.isLoading || !next.hasValue) return;
    unawaited(syncPassCacheOwner(prefs, next.value?.uid));
  }, fireImmediately: true);
});
