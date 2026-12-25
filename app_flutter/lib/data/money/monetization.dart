// lib/data/money/monetization.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/config/app_config.dart';

/// Launch pricing flags (be#67): what the platform charges is decided by the
/// server; the app only hides what is switched off. Mirrors booking-be
/// `packages/domain/src/monetization.ts` (`monetizationOf`).
@immutable
class Monetization {
  const Monetization({
    required this.enabled,
    required this.freeBookingsPerAccount,
    required this.verificationFeeRequired,
    required this.platformFeeBp,
  });

  /// No fee, three free orders, no verification fee.
  static const launch = Monetization(
    enabled: false,
    freeBookingsPerAccount: 3,
    verificationFeeRequired: false,
    platformFeeBp: 0,
  );

  static const _maxFreeBookings = 1000;
  static const _maxFeeBp = 10000;

  /// Master switch: while false no fee is charged, whatever the rest says.
  final bool enabled;

  /// Orders of an account that carry no platform fee.
  final int freeBookingsPerAccount;

  /// Raw flag; read [feeRequired] for the effective value.
  final bool verificationFeeRequired;

  /// Platform commission in basis points, meaningful while [enabled].
  final int platformFeeBp;

  /// S21 asks for the verification fee only when monetization is on and the
  /// fee flag is on (`verificationFeeRequiredOf`).
  bool get feeRequired => enabled && verificationFeeRequired;

  /// Parses the `monetization` section field by field: a missing or
  /// out-of-range field reads its launch value, so a typo never switches fees
  /// on.
  static Monetization parse(Object? raw) {
    if (raw is! Map) return launch;
    final enabled = raw['enabled'];
    final free = raw['freeBookingsPerAccount'];
    final verification = raw['verificationFeeRequired'];
    final bp = raw['platformFeeBp'];
    return Monetization(
      enabled: enabled is bool ? enabled : launch.enabled,
      freeBookingsPerAccount:
          free is int && free >= 0 && free <= _maxFreeBookings
          ? free
          : launch.freeBookingsPerAccount,
      verificationFeeRequired: verification is bool
          ? verification
          : launch.verificationFeeRequired,
      platformFeeBp: bp is int && bp >= 0 && bp <= _maxFeeBp
          ? bp
          : launch.platformFeeBp,
    );
  }

  /// The block of [config]; launch values when the server sends none.
  static Monetization fromConfig(AppConfig config) =>
      parse(config.section('monetization'));

  @override
  bool operator ==(Object other) =>
      other is Monetization &&
      other.enabled == enabled &&
      other.freeBookingsPerAccount == freeBookingsPerAccount &&
      other.verificationFeeRequired == verificationFeeRequired &&
      other.platformFeeBp == platformFeeBp;

  @override
  int get hashCode => Object.hash(
    enabled,
    freeBookingsPerAccount,
    verificationFeeRequired,
    platformFeeBp,
  );
}
