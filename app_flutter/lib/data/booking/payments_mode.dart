import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Whether the fake-transfer UI may exist in this build (be#25): never in a
/// release build, whatever `--dart-define` it got; in debug/profile only
/// while `REAL_PAYMENTS` is not `true`.
bool fakePaymentsAllowed({required bool release, required bool realFlag}) =>
    !release && !realFlag;

/// Compile-time form of [fakePaymentsAllowed]. A `const`, so code behind
/// `if (!kFakePaymentsAllowed)` is removed from release builds.
const bool kFakePaymentsAllowed =
    !kReleaseMode && !bool.fromEnvironment('REAL_PAYMENTS');

/// Whether real payment gateways are on: always in release builds; in
/// debug/profile only with `--dart-define=REAL_PAYMENTS=true`. Tests override it.
final realPaymentsProvider = Provider<bool>((ref) => !kFakePaymentsAllowed);
