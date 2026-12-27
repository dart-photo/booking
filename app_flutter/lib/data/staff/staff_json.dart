// lib/data/staff/staff_json.dart
import 'package:photobooking/data/http/api_client.dart';

Never _malformed() => throw const ApiException(200, ApiException.malformed);

/// Strict reader for the staff answers: a missing or mistyped field is
/// `ApiException(200, 'malformed')`, which never says which value it was.
/// Fields the app does not read are ignored, so the server may add some.
extension type StaffJson._(Map<String, dynamic> _m) {
  factory StaffJson(Object? json) =>
      json is Map<String, dynamic> ? StaffJson._(json) : _malformed();

  T _as<T>(String key) => switch (_m[key]) {
    final T v => v,
    _ => _malformed(),
  };

  String str(String key) => _as<String>(key);
  String? optStr(String key) => _as<String?>(key);
  bool boolean(String key) => _as<bool>(key);

  /// Counts and money: đồng are whole numbers, `1.5` is refused.
  int integer(String key) => _as<int>(key);
  int? optInteger(String key) => _as<int?>(key);

  /// A UTC instant; without the `Z` it would be read in the phone's own zone.
  DateTime time(String key) => optTime(key) ?? _malformed();
  DateTime? optTime(String key) {
    final v = optStr(key);
    if (v == null) return null;
    final at = v.endsWith('Z') ? DateTime.tryParse(v) : null;
    return at ?? _malformed();
  }

  StaffJson object(String key) => StaffJson(_m[key]);
  StaffJson? optObject(String key) => _m[key] == null ? null : object(key);
  T? optObjectAs<T>(String key, T Function(Object? json) read) =>
      _as<Map<String, dynamic>?>(key) == null ? null : read(_m[key]);
  List<T> list<T>(String key, T Function(Object? json) read) => [
    for (final item in _as<List<dynamic>>(key)) read(item),
  ];
  List<T>? optList<T>(String key, T Function(Object? json) read) =>
      _m[key] == null ? null : list(key, read);
}
