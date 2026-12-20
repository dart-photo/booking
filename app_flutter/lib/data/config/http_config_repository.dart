import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/config/config_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// [ConfigRepository] over booking-be `GET /v1/config` (public, no token),
/// with the last good body and its ETag kept in [SharedPreferences]
/// (stale-while-revalidate).
///
/// Uses its own [http.Client] rather than [ApiClient], which always attaches
/// a bearer token: the config is read before sign-in.
class HttpConfigRepository implements ConfigRepository {
  HttpConfigRepository({
    required this._uriFor,
    required this._prefs,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _http = client ?? http.Client();

  static const bodyKey = 'config.json';
  static const etagKey = 'config.etag';

  final Uri Function(String path) _uriFor;
  final SharedPreferences _prefs;
  final http.Client _http;
  final Duration timeout;

  @override
  Future<AppConfig> load() async {
    final cached = _cached();
    if (cached != null) return cached.config;
    final fresh = await _fetch(null);
    if (fresh == null) {
      // 304 without a usable cache: cannot happen without an ETag sent.
      throw const ConfigLoadException(304, ConfigLoadException.invalidBody);
    }
    return fresh;
  }

  @override
  Future<AppConfig?> refresh() async {
    final cached = _cached();
    try {
      return await _fetch(cached?.etag);
    } on ConfigLoadException catch (e) {
      debugPrint('config refresh failed: $e');
      return null;
    }
  }

  /// The stored copy, or null; a copy that no longer parses (an older schema,
  /// a corrupt write) is dropped.
  ({AppConfig config, String? etag})? _cached() {
    final raw = _prefs.getString(bodyKey);
    if (raw == null) return null;
    try {
      return (
        config: AppConfig.fromJson(jsonDecode(raw)),
        etag: _prefs.getString(etagKey),
      );
    } on FormatException {
      unawaited(_prefs.remove(bodyKey));
      unawaited(_prefs.remove(etagKey));
      return null;
    }
  }

  /// The config from the server and stored; null on `304`.
  Future<AppConfig?> _fetch(String? etag) async {
    final http.Response res;
    try {
      res = await _http
          .get(
            _uriFor(ApiPaths.config),
            headers: {'accept': 'application/json', 'if-none-match': ?etag},
          )
          .timeout(timeout);
    } on Exception {
      // TimeoutException, http.ClientException, SocketException, ...
      throw const ConfigLoadException(0, ConfigLoadException.network);
    }
    if (res.statusCode == 304 && etag != null) return null;
    if (res.statusCode != 200) {
      throw ConfigLoadException(res.statusCode, errorCodeOf(res.body));
    }
    final body = utf8.decode(res.bodyBytes);
    final AppConfig config;
    try {
      config = AppConfig.fromJson(jsonDecode(body));
    } on FormatException {
      throw const ConfigLoadException(200, ConfigLoadException.invalidBody);
    }
    await _prefs.setString(bodyKey, body);
    final newEtag = res.headers['etag'];
    if (newEtag == null) {
      await _prefs.remove(etagKey);
    } else {
      await _prefs.setString(etagKey, newEtag);
    }
    return config;
  }
}
