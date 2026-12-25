import 'package:flutter/foundation.dart';

import 'package:photobooking/data/config/app_config.dart';

/// A Vietnamese bank a payout account can be held at. The catalogue comes from
/// the API config ([vnBanks], be#65).
@immutable
class VnBank {
  const VnBank({
    required this.code,
    required this.bin,
    required this.shortName,
    required this.name,
  });

  factory VnBank.fromConfig(ConfigBank b) =>
      VnBank(code: b.code, bin: b.bin, shortName: b.shortName, name: b.name);

  final String code;
  final String bin;
  final String shortName;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is VnBank &&
      other.code == code &&
      other.bin == bin &&
      other.shortName == shortName &&
      other.name == name;

  @override
  int get hashCode => Object.hash(code, bin, shortName, name);
}

final _vnBanks = ConfigDerived<List<VnBank>>(
  (c) => List.unmodifiable(c.banks.map(VnBank.fromConfig)),
);

/// The banks of the API config (`GET /v1/config` `banks`, booking-be
/// `VN_BANKS`), in the server's order.
List<VnBank> get vnBanks => _vnBanks.value;

/// The bank with this exact code, or null.
VnBank? bankByCode(String code) {
  for (final b in vnBanks) {
    if (b.code == code) return b;
  }
  return null;
}
