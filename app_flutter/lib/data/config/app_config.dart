import 'dart:convert';

import 'package:flutter/foundation.dart';

/// The configuration the app reads from booking-be `GET /v1/config` (be#65):
/// banks, payout-account limits, areas, taxonomy, upload limits and money
/// policy. The server builds it from the same domain constants its use cases
/// use, so the app holds no copy of them.
///
/// [current] is set once at start-up (`bootstrapConfig`) and by tests
/// (`test/flutter_test_config.dart` loads the contract snapshot), so the old
/// top-level names (`vnBanks`, `kSpecialties`, ...) read it synchronously.
@immutable
class AppConfig {
  const AppConfig({
    required this.version,
    required this.banks,
    required this.payoutAccount,
    required this.areas,
    required this.taxonomy,
    required this.uploadPurposes,
    required this.money,
    this.backgroundLocation = const BackgroundLocationFlags(),
    this.extra = const {},
  });

  /// The only schema version this build understands.
  static const int schemaVersion = 1;

  /// Taxonomy groups as named on the wire.
  static const taxonomyGroups = [
    'specialties',
    'styles',
    'extras',
    'languages',
    'audiences',
  ];

  static const _coreKeys = {
    'version',
    'banks',
    'payoutAccount',
    'areas',
    'taxonomy',
    'upload',
    'money',
    'backgroundLocation',
  };

  final int version;
  final List<ConfigBank> banks;
  final PayoutAccountLimits payoutAccount;
  final List<ConfigArea> areas;

  /// Keyed by the wire group name (`specialties`, `styles`, ...); every group
  /// of [taxonomyGroups] is present, possibly empty.
  final Map<String, List<ConfigOption>> taxonomy;
  final List<UploadPurposeSpec> uploadPurposes;
  final MoneyPolicy money;
  final BackgroundLocationFlags backgroundLocation;

  /// Top-level sections this build does not model (for example `monetization`,
  /// registered by later backend clusters).
  final Map<String, Object?> extra;

  /// One section the app does not model, or null.
  Object? section(String name) => extra[name];

  /// Items of one taxonomy group (empty when the server has none).
  List<ConfigOption> taxonomyGroup(String group) => taxonomy[group] ?? const [];

  /// Parses a `GET /v1/config` body. Throws [FormatException] for a wrong
  /// type, a missing core section or another schema [version]. Empty lists are
  /// valid; a missing `upload` section gives no [uploadPurposes].
  static AppConfig fromJson(Object? json) {
    final m = _map(json, 'config');
    final version = _int(m, 'version');
    if (version != schemaVersion) {
      throw FormatException('config version $version is not $schemaVersion');
    }
    final tax = _map(m['taxonomy'], 'taxonomy');
    final upload = m['upload'];
    return AppConfig(
      version: version,
      banks: List.unmodifiable(
        _list(m, 'banks').map((e) => ConfigBank.fromJson(_map(e, 'bank'))),
      ),
      payoutAccount: PayoutAccountLimits.fromJson(
        _map(m['payoutAccount'], 'payoutAccount'),
      ),
      areas: List.unmodifiable(
        _list(m, 'areas').map((e) => ConfigArea.fromJson(_map(e, 'area'))),
      ),
      taxonomy: Map.unmodifiable({
        for (final g in taxonomyGroups)
          g: List<ConfigOption>.unmodifiable(
            _list(tax, g).map((e) => ConfigOption.fromJson(_map(e, g))),
          ),
      }),
      uploadPurposes: upload == null
          ? const []
          : List.unmodifiable(
              _list(
                _map(upload, 'upload'),
                'purposes',
              ).map((e) => UploadPurposeSpec.fromJson(_map(e, 'purpose'))),
            ),
      money: MoneyPolicy.fromJson(_map(m['money'], 'money')),
      backgroundLocation: BackgroundLocationFlags.fromJson(
        m['backgroundLocation'],
      ),
      extra: Map.unmodifiable({
        for (final e in m.entries)
          if (!_coreKeys.contains(e.key)) e.key: e.value,
      }),
    );
  }

  Map<String, Object?> toJson() => {
    'version': version,
    'banks': [for (final b in banks) b.toJson()],
    'payoutAccount': payoutAccount.toJson(),
    'areas': [for (final a in areas) a.toJson()],
    'taxonomy': {
      for (final e in taxonomy.entries)
        e.key: [for (final o in e.value) o.toJson()],
    },
    if (uploadPurposes.isNotEmpty)
      'upload': {
        'purposes': [for (final p in uploadPurposes) p.toJson()],
      },
    'money': money.toJson(),
    'backgroundLocation': backgroundLocation.toJson(),
    ...extra,
  };

  static AppConfig? _current;

  /// The configuration in use. Throws a [StateError] before [use].
  static AppConfig get current =>
      _current ??
      (throw StateError(
        'AppConfig.current read before the config was loaded '
        '(bootstrapConfig, or AppConfig.use in tests)',
      ));

  static bool get isLoaded => _current != null;

  /// Makes [config] the one [current] returns.
  static void use(AppConfig config) => _current = config;

  /// Forgets [current] (tests only).
  @visibleForTesting
  static void debugReset() => _current = null;

  @override
  bool operator ==(Object other) =>
      other is AppConfig && jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// A Vietnamese bank a payout account can be held at (booking-be `VN_BANKS`).
@immutable
class ConfigBank {
  const ConfigBank({
    required this.code,
    required this.bin,
    required this.shortName,
    required this.name,
  });

  factory ConfigBank.fromJson(Map<String, Object?> m) => ConfigBank(
    code: _str(m, 'code'),
    bin: _str(m, 'bin'),
    shortName: _str(m, 'shortName'),
    name: _str(m, 'name'),
  );

  final String code;
  final String bin;
  final String shortName;
  final String name;

  Map<String, Object?> toJson() => {
    'code': code,
    'bin': bin,
    'shortName': shortName,
    'name': name,
  };

  @override
  bool operator ==(Object other) =>
      other is ConfigBank &&
      other.code == code &&
      other.bin == bin &&
      other.shortName == shortName &&
      other.name == name;

  @override
  int get hashCode => Object.hash(code, bin, shortName, name);
}

/// Input limits of the payout account form (S06.06).
@immutable
class PayoutAccountLimits {
  const PayoutAccountLimits({
    required this.accountNumberMin,
    required this.accountNumberMax,
    required this.holderNameMin,
    required this.holderNameMax,
    required this.accountChangeDelayHours,
  });

  factory PayoutAccountLimits.fromJson(Map<String, Object?> m) =>
      PayoutAccountLimits(
        accountNumberMin: _int(m, 'accountNumberMin'),
        accountNumberMax: _int(m, 'accountNumberMax'),
        holderNameMin: _int(m, 'holderNameMin'),
        holderNameMax: _int(m, 'holderNameMax'),
        accountChangeDelayHours: _int(m, 'accountChangeDelayHours'),
      );

  final int accountNumberMin;
  final int accountNumberMax;
  final int holderNameMin;
  final int holderNameMax;
  final int accountChangeDelayHours;

  Map<String, Object?> toJson() => {
    'accountNumberMin': accountNumberMin,
    'accountNumberMax': accountNumberMax,
    'holderNameMin': holderNameMin,
    'holderNameMax': holderNameMax,
    'accountChangeDelayHours': accountChangeDelayHours,
  };

  @override
  bool operator ==(Object other) =>
      other is PayoutAccountLimits &&
      other.accountNumberMin == accountNumberMin &&
      other.accountNumberMax == accountNumberMax &&
      other.holderNameMin == holderNameMin &&
      other.holderNameMax == holderNameMax &&
      other.accountChangeDelayHours == accountChangeDelayHours;

  @override
  int get hashCode => Object.hash(
    accountNumberMin,
    accountNumberMax,
    holderNameMin,
    holderNameMax,
    accountChangeDelayHours,
  );
}

/// A district or city of the area catalogue, with its public centre.
@immutable
class ConfigArea {
  const ConfigArea({
    required this.code,
    required this.parentCode,
    required this.level,
    required this.name,
    required this.lat,
    required this.lng,
  });

  factory ConfigArea.fromJson(Map<String, Object?> m) {
    final parent = m['parentCode'];
    if (parent != null && parent is! String) {
      throw const FormatException('area.parentCode must be a string or null');
    }
    return ConfigArea(
      code: _str(m, 'code'),
      parentCode: parent as String?,
      level: _str(m, 'level'),
      name: _str(m, 'name'),
      lat: _double(m, 'lat'),
      lng: _double(m, 'lng'),
    );
  }

  final String code;
  final String? parentCode;

  /// `province` or `area`.
  final String level;
  final String name;
  final double lat;
  final double lng;

  Map<String, Object?> toJson() => {
    'code': code,
    'parentCode': parentCode,
    'level': level,
    'name': name,
    'lat': lat,
    'lng': lng,
  };

  @override
  bool operator ==(Object other) =>
      other is ConfigArea &&
      other.code == code &&
      other.parentCode == parentCode &&
      other.level == level &&
      other.name == name &&
      other.lat == lat &&
      other.lng == lng;

  @override
  int get hashCode => Object.hash(code, parentCode, level, name, lat, lng);
}

/// One taxonomy item: a stable code and its Vietnamese label.
@immutable
class ConfigOption {
  const ConfigOption({required this.id, required this.labelVi});

  factory ConfigOption.fromJson(Map<String, Object?> m) =>
      ConfigOption(id: _str(m, 'id'), labelVi: _str(m, 'labelVi'));

  final String id;
  final String labelVi;

  Map<String, Object?> toJson() => {'id': id, 'labelVi': labelVi};

  @override
  bool operator ==(Object other) =>
      other is ConfigOption && other.id == id && other.labelVi == labelVi;

  @override
  int get hashCode => Object.hash(id, labelVi);
}

/// Size and cache limits of one upload purpose (`ImagePurpose.code`).
@immutable
class UploadPurposeSpec {
  const UploadPurposeSpec({
    required this.code,
    required this.longSide,
    required this.quality,
    required this.maxBytes,
    required this.cacheControl,
    required this.visibility,
  });

  factory UploadPurposeSpec.fromJson(Map<String, Object?> m) =>
      UploadPurposeSpec(
        code: _str(m, 'code'),
        longSide: _int(m, 'longSide'),
        quality: _int(m, 'quality'),
        maxBytes: _int(m, 'maxBytes'),
        cacheControl: _str(m, 'cacheControl'),
        visibility: _str(m, 'visibility'),
      );

  final String code;
  final int longSide;
  final int quality;
  final int maxBytes;
  final String cacheControl;

  /// `public` or `private`.
  final String visibility;

  Map<String, Object?> toJson() => {
    'code': code,
    'longSide': longSide,
    'quality': quality,
    'maxBytes': maxBytes,
    'cacheControl': cacheControl,
    'visibility': visibility,
  };

  @override
  bool operator ==(Object other) =>
      other is UploadPurposeSpec &&
      other.code == code &&
      other.longSide == longSide &&
      other.quality == quality &&
      other.maxBytes == maxBytes &&
      other.cacheControl == cacheControl &&
      other.visibility == visibility;

  @override
  int get hashCode =>
      Object.hash(code, longSide, quality, maxBytes, cacheControl, visibility);
}

/// The money policy the server applies. The app only reports it; the rules
/// themselves (100% up front, escrow) are set by the domain.
@immutable
class MoneyPolicy {
  const MoneyPolicy({
    required this.upfrontPercent,
    required this.draftExpiryMinutes,
    required this.maxBookingDaysAhead,
    required this.acceptDeadlineHours,
    required this.paymentExpiryMinutes,
    required this.maxPaymentAttempts,
    required this.disputeWindowHours,
    required this.escrowReleaseDelayHours,
    required this.defaultRevisions,
    required this.revisionsMax,
    required this.paymentMethods,
    required this.feeBp,
    required this.individualTaxBp,
  });

  factory MoneyPolicy.fromJson(Map<String, Object?> m) {
    final payout = _map(m['payout'], 'money.payout');
    return MoneyPolicy(
      upfrontPercent: _int(m, 'upfrontPercent'),
      draftExpiryMinutes: _int(m, 'draftExpiryMinutes'),
      maxBookingDaysAhead: _int(m, 'maxBookingDaysAhead'),
      acceptDeadlineHours: _int(m, 'acceptDeadlineHours'),
      paymentExpiryMinutes: _int(m, 'paymentExpiryMinutes'),
      maxPaymentAttempts: _int(m, 'maxPaymentAttempts'),
      disputeWindowHours: _int(m, 'disputeWindowHours'),
      escrowReleaseDelayHours: _int(m, 'escrowReleaseDelayHours'),
      defaultRevisions: _int(m, 'defaultRevisions'),
      revisionsMax: _int(m, 'revisionsMax'),
      paymentMethods: List.unmodifiable(
        _list(m, 'paymentMethods').map((e) {
          if (e is! String) {
            throw const FormatException('money.paymentMethods: not a string');
          }
          return e;
        }),
      ),
      feeBp: _intMap(payout, 'feeBp'),
      individualTaxBp: _intMap(payout, 'individualTaxBp'),
    );
  }

  final int upfrontPercent;
  final int draftExpiryMinutes;
  final int maxBookingDaysAhead;
  final int acceptDeadlineHours;
  final int paymentExpiryMinutes;
  final int maxPaymentAttempts;
  final int disputeWindowHours;
  final int escrowReleaseDelayHours;
  final int defaultRevisions;
  final int revisionsMax;

  /// Payment method codes (`bank_qr`, `momo`, `zalopay`).
  final List<String> paymentMethods;

  /// Platform fee in basis points by provider type.
  final Map<String, int> feeBp;

  /// Tax withheld from individuals in basis points (`vat`, `pit`).
  final Map<String, int> individualTaxBp;

  Map<String, Object?> toJson() => {
    'upfrontPercent': upfrontPercent,
    'draftExpiryMinutes': draftExpiryMinutes,
    'maxBookingDaysAhead': maxBookingDaysAhead,
    'acceptDeadlineHours': acceptDeadlineHours,
    'paymentExpiryMinutes': paymentExpiryMinutes,
    'maxPaymentAttempts': maxPaymentAttempts,
    'disputeWindowHours': disputeWindowHours,
    'escrowReleaseDelayHours': escrowReleaseDelayHours,
    'defaultRevisions': defaultRevisions,
    'revisionsMax': revisionsMax,
    'paymentMethods': paymentMethods,
    'payout': {'feeBp': feeBp, 'individualTaxBp': individualTaxBp},
  };

  @override
  bool operator ==(Object other) =>
      other is MoneyPolicy &&
      jsonEncode(other.toJson()) == jsonEncode(toJson());

  @override
  int get hashCode => jsonEncode(toJson()).hashCode;
}

/// be#193: whether an online photographer's position may be followed with the
/// screen off, per platform. Off unless the server says `true`: a wrong or
/// missing section must never switch it on, nor stop the app from starting.
@immutable
class BackgroundLocationFlags {
  const BackgroundLocationFlags({this.android = false, this.ios = false});

  factory BackgroundLocationFlags.fromJson(Object? json) => json is Map
      ? BackgroundLocationFlags(
          android: json['android'] == true,
          ios: json['ios'] == true,
        )
      : const BackgroundLocationFlags();

  final bool android;
  final bool ios;

  Map<String, Object?> toJson() => {'android': android, 'ios': ios};

  @override
  bool operator ==(Object other) =>
      other is BackgroundLocationFlags &&
      other.android == android &&
      other.ios == ios;

  @override
  int get hashCode => Object.hash(android, ios);
}

Map<String, Object?> _map(Object? v, String what) {
  if (v is! Map) throw FormatException('$what must be an object');
  final out = <String, Object?>{};
  for (final e in v.entries) {
    final key = e.key;
    if (key is! String) {
      throw FormatException('$what: key $key is not a string');
    }
    out[key] = e.value;
  }
  return out;
}

List<Object?> _list(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v is List) return v;
  throw FormatException('$key must be a list');
}

String _str(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v is String) return v;
  throw FormatException('$key must be a string');
}

int _int(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v is int) return v;
  throw FormatException('$key must be an integer');
}

double _double(Map<String, Object?> m, String key) {
  final v = m[key];
  if (v is num) return v.toDouble();
  throw FormatException('$key must be a number');
}

Map<String, int> _intMap(Map<String, Object?> m, String key) {
  final inner = _map(m[key], key);
  return Map.unmodifiable({for (final k in inner.keys) k: _int(inner, k)});
}

/// A value computed from [AppConfig.current], rebuilt only when another
/// config is [AppConfig.use]d, so the getters that replaced the old constants
/// return the same instances for the whole session.
class ConfigDerived<T> {
  ConfigDerived(this._build);

  final T Function(AppConfig config) _build;
  AppConfig? _from;
  T? _value;

  T get value {
    final c = AppConfig.current;
    if (!identical(c, _from)) {
      _value = _build(c);
      _from = c;
    }
    return _value as T;
  }
}
