// lib/data/http/api_client.dart
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'package:photobooking/data/app_check/app_check_token_source.dart';
import 'package:photobooking/data/auth/id_token_source.dart';

/// A failed call to the self-hosted API. [code] is the server's stable error
/// code (`contact_locked`, `not_found`, …) or one of the client-side codes
/// below. Never carries the response body, so nothing private reaches logs;
/// only [details] does, the string values of the envelope's `details` (the
/// offending form `field`, a `day`, an `opensAt`: structured, never user text)
/// and [rawDetails], the whole `details` object (a list of conflicting days
/// with their reasons: also structured, never user text).
class ApiException implements Exception {
  const ApiException(this.status, this.code, [this.details, this.rawDetails]);
  final int status;
  final String code;
  final Map<String, String>? details;
  final Map<String, Object?>? rawDetails;

  /// The form field the server blamed (`details.field`), if any.
  String? get field => details?['field'];

  int get statusCode => status;

  static const network = 'network';
  static const malformed = 'malformed';
  static const unauthenticated = 'unauthenticated';

  @override
  String toString() => 'ApiException($status, $code)';
}

/// Reads `code` from the error envelope `{code, message, requestId}`.
String errorCodeOf(String body) {
  try {
    final json = jsonDecode(body);
    if (json is Map && json['code'] is String) return json['code'] as String;
    return 'unknown';
  } on FormatException {
    return 'unknown';
  }
}

/// The string values of `details` in the error envelope; null when there are
/// none. Other value types are dropped.
Map<String, String>? errorDetailsOf(String body) {
  try {
    final json = jsonDecode(body);
    if (json is! Map || json['details'] is! Map) return null;
    final out = <String, String>{
      for (final e in (json['details'] as Map).entries)
        if (e.key is String && e.value is String)
          e.key as String: e.value as String,
    };
    return out.isEmpty ? null : out;
  } on FormatException {
    return null;
  }
}

/// The whole `details` object of the error envelope; null when there is none.
Map<String, Object?>? errorRawDetailsOf(String body) {
  try {
    final json = jsonDecode(body);
    if (json is! Map || json['details'] is! Map) return null;
    final out = <String, Object?>{
      for (final e in (json['details'] as Map).entries)
        if (e.key is String) e.key as String: e.value,
    };
    return out.isEmpty ? null : out;
  } on FormatException {
    return null;
  }
}

/// [path] (starting with `/v1/`) under [baseUrl], which may carry a path
/// prefix of its own. Shared by [ApiClient.uriFor] and the clients that must
/// call the API without a token (the config at start-up).
Uri apiUri(Uri baseUrl, String path, [Map<String, String>? query]) {
  final prefix = baseUrl.path.endsWith('/')
      ? baseUrl.path.substring(0, baseUrl.path.length - 1)
      : baseUrl.path;
  return baseUrl.replace(
    path: '$prefix$path',
    queryParameters: query == null || query.isEmpty ? null : query,
  );
}

/// The App Check token of [source], or null when it has none or fails: a
/// request is never dropped because App Check failed; the server decides (be#27
/// G8). Shared by [ApiClient] and the realtime channel.
Future<String?> appCheckTokenOf(
  AppCheckTokenSource source,
  bool forceRefresh,
) async {
  try {
    return await source.token(forceRefresh: forceRefresh);
  } catch (_) {
    return null;
  }
}

/// The answer of [ApiClient.getConditional].
class ConditionalResponse {
  const ConditionalResponse(this.body, this.etag, [this.notModified = false]);
  final Object? body;
  final String? etag;
  final bool notModified;
}

/// One instance per app: a single `http.Client` keeps connections alive and
/// (on mobile, through `dart:io`) asks for and inflates gzip by itself.
class ApiClient {
  ApiClient({
    required this.baseUrl,
    required this.tokens,
    this.appCheck = const NoAppCheckTokenSource(),
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
  }) : _http = client ?? http.Client();

  final Uri baseUrl;
  final IdTokenSource tokens;

  /// Firebase App Check token sent as `x-firebase-appcheck` (be#27).
  final AppCheckTokenSource appCheck;
  final http.Client _http;
  final Duration timeout;

  Future<Object?> get(
    String path, {
    Map<String, String>? query,
    String? idempotencyKey,
  }) => _send('GET', path, query: query, idempotencyKey: idempotencyKey);

  /// [timeout] replaces the client's own for this call (a large body).
  Future<Object?> post(
    String path,
    Map<String, Object?> body, {
    Map<String, String>? query,
    String? idempotencyKey,
    Duration? timeout,
  }) => _send(
    'POST',
    path,
    body: body,
    query: query,
    idempotencyKey: idempotencyKey,
    timeout: timeout,
  );

  Future<Object?> put(
    String path,
    Map<String, Object?> body, {
    Map<String, String>? query,
    String? idempotencyKey,
  }) => _send(
    'PUT',
    path,
    body: body,
    query: query,
    idempotencyKey: idempotencyKey,
  );

  Future<Object?> patch(
    String path,
    Map<String, Object?> body, {
    Map<String, String>? query,
    String? idempotencyKey,
  }) => _send(
    'PATCH',
    path,
    body: body,
    query: query,
    idempotencyKey: idempotencyKey,
  );

  Future<Object?> delete(
    String path, {
    Map<String, String>? query,
    String? idempotencyKey,
  }) => _send('DELETE', path, query: query, idempotencyKey: idempotencyKey);

  /// A GET that sends [ifNoneMatch] and also returns the response `ETag`.
  /// `304` comes back as [ConditionalResponse.notModified] with no body.
  Future<ConditionalResponse> getConditional(
    String path, {
    Map<String, String>? query,
    String? ifNoneMatch,
  }) async {
    final headers = {'if-none-match': ?ifNoneMatch};
    var res = await _once(
      'GET',
      path,
      query: query,
      forceRefresh: false,
      extraHeaders: headers,
    );
    if (res.statusCode == 401) {
      res = await _once(
        'GET',
        path,
        query: query,
        forceRefresh: true,
        extraHeaders: headers,
      );
    }
    final status = res.statusCode;
    final text = utf8.decode(res.bodyBytes);
    if (status == 304) {
      return ConditionalResponse(
        null,
        res.headers['etag'] ?? ifNoneMatch,
        true,
      );
    }
    if (status >= 200 && status < 300) {
      if (text.isEmpty) return ConditionalResponse(null, res.headers['etag']);
      try {
        return ConditionalResponse(jsonDecode(text), res.headers['etag']);
      } on FormatException {
        throw const ApiException(200, ApiException.malformed);
      }
    }
    throw ApiException(
      status,
      errorCodeOf(text),
      errorDetailsOf(text),
      errorRawDetailsOf(text),
    );
  }

  void close() => _http.close();

  Uri uriFor(String path, [Map<String, String>? query]) =>
      apiUri(baseUrl, path, query);

  Future<Object?> _send(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? query,
    String? idempotencyKey,
    Duration? timeout,
  }) async {
    var res = await _once(
      method,
      path,
      body: body,
      query: query,
      idempotencyKey: idempotencyKey,
      timeout: timeout,
      forceRefresh: false,
    );
    if (res.statusCode == 401) {
      res = await _once(
        method,
        path,
        body: body,
        query: query,
        idempotencyKey: idempotencyKey,
        timeout: timeout,
        forceRefresh: true,
      );
    }
    final status = res.statusCode;
    final text = utf8.decode(res.bodyBytes);
    if (status >= 200 && status < 300) {
      if (text.isEmpty) return null;
      try {
        return jsonDecode(text);
      } on FormatException {
        throw const ApiException(200, ApiException.malformed);
      }
    }
    throw ApiException(
      status,
      errorCodeOf(text),
      errorDetailsOf(text),
      errorRawDetailsOf(text),
    );
  }

  Future<http.Response> _once(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String>? query,
    String? idempotencyKey,
    required bool forceRefresh,
    Map<String, String>? extraHeaders,
    Duration? timeout,
  }) async {
    final limit = timeout ?? this.timeout;
    final token = await tokens.token(forceRefresh: forceRefresh);
    if (token == null) {
      throw const ApiException(401, ApiException.unauthenticated);
    }
    final appCheckToken = await appCheckTokenOf(appCheck, forceRefresh);
    final req = http.Request(method, uriFor(path, query))
      ..headers['authorization'] = 'Bearer $token'
      ..headers['accept'] = 'application/json';
    if (appCheckToken != null) {
      req.headers['x-firebase-appcheck'] = appCheckToken;
    }
    if (extraHeaders != null) req.headers.addAll(extraHeaders);
    if (idempotencyKey != null) {
      req.headers['idempotency-key'] = idempotencyKey;
    }
    if (body != null) {
      req.headers['content-type'] = 'application/json';
      req.body = jsonEncode(body);
    }
    try {
      final streamed = await _http.send(req).timeout(limit);
      return await http.Response.fromStream(streamed).timeout(limit);
    } on TimeoutException {
      throw const ApiException(0, ApiException.network);
    } on http.ClientException {
      throw const ApiException(0, ApiException.network);
    }
  }
}
