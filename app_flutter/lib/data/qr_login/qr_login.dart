// lib/data/qr_login/qr_login.dart
import 'package:flutter/foundation.dart';

/// What a web dashboard login QR carries (#436): the session id and the scan
/// token, never the desktop's claim secret.
///
/// The QR text is `dartbooking://qr-login?v=1&s=<sessionId>&t=<scanToken>`,
/// built by booking-be `qr_codec.ts` (`qrPayloadOf`); [tryParse] is as strict
/// as its `parseQrPayload`.
@immutable
class QrLoginPayload {
  const QrLoginPayload({required this.sessionId, required this.scanToken});

  final String sessionId;
  final String scanToken;

  static const scheme = 'dartbooking://qr-login';
  static const _maxLength = 200;
  static final _sessionId = RegExp(r'^[0-9A-HJKMNP-TV-Z]{26}$');
  static final _secret = RegExp(r'^[A-Za-z0-9_-]{43}$');

  /// The payload of a login QR, or null for anything else: the exact prefix
  /// `dartbooking://qr-login?`, exactly the keys `v`, `s` and `t` once each,
  /// `v=1`, a ULID session id, a 43-character base64url token, ≤ 200 chars.
  static QrLoginPayload? tryParse(String raw) {
    if (raw.length > _maxLength || !raw.startsWith('$scheme?')) return null;
    final query = raw.substring(scheme.length + 1);
    final Map<String, List<String>> params;
    try {
      params = Uri(query: query).queryParametersAll;
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
    if (params.length != 3 ||
        params.values.any((v) => v.length != 1) ||
        params['v']?.single != '1') {
      return null;
    }
    final s = params['s']?.single;
    final t = params['t']?.single;
    if (s == null || t == null) return null;
    if (!_sessionId.hasMatch(s) || !_secret.hasMatch(t)) return null;
    return QrLoginPayload(sessionId: s, scanToken: t);
  }

  @override
  bool operator ==(Object other) =>
      other is QrLoginPayload &&
      other.sessionId == sessionId &&
      other.scanToken == scanToken;

  @override
  int get hashCode => Object.hash(sessionId, scanToken);

  /// Never prints the scan token.
  @override
  String toString() => 'QrLoginPayload($sessionId)';
}

/// Why the caller may approve dashboard sign-ins (`QrLoginPreview.accountKind`).
enum QrLoginAccountKind {
  staff('staff'),
  studioOwner('studio_owner'),
  staffAndStudioOwner('staff_and_studio_owner');

  const QrLoginAccountKind(this.wire);
  final String wire;

  static QrLoginAccountKind fromWire(String? value) => values.firstWhere(
    (k) => k.wire == value,
    orElse: () => QrLoginAccountKind.staff,
  );
}

/// What the phone shows before approving (`previewQrLoginSession`).
@immutable
class QrLoginPreview {
  const QrLoginPreview({
    required this.sessionId,
    required this.createdAt,
    required this.expiresAt,
    required this.matchChoices,
    required this.accountKind,
    this.deviceLabel,
    this.ipHint,
  });

  factory QrLoginPreview.fromJson(Map<String, Object?> json) => QrLoginPreview(
    sessionId: json['sessionId']! as String,
    deviceLabel: json['deviceLabel'] as String?,
    ipHint: json['ipHint'] as String?,
    createdAt: DateTime.parse(json['createdAt']! as String).toUtc(),
    expiresAt: DateTime.parse(json['expiresAt']! as String).toUtc(),
    matchChoices: [
      for (final c in json['matchChoices']! as List<Object?>) c! as String,
    ],
    accountKind: QrLoginAccountKind.fromWire(json['accountKind'] as String?),
  );

  final String sessionId;

  /// `<Browser> · <OS>` of the desktop; null when unknown.
  final String? deviceLabel;

  /// The desktop's masked IP (`113.161.*.*`); null when unknown.
  final String? ipHint;
  final DateTime createdAt;
  final DateTime expiresAt;

  /// Three distinct 2-digit numbers, one of them the desktop's.
  final List<String> matchChoices;
  final QrLoginAccountKind accountKind;
}

/// Why a QR login step failed.
enum QrLoginErrorCode {
  /// `qr_login_not_allowed`: neither staff nor a studio owner, or the account
  /// is being deleted.
  notAllowed,

  /// `qr_login_expired`: expired or rejected; the desktop loads a new QR.
  expired,

  /// `qr_login_used`: scanned by another account, approved or claimed.
  used,

  /// `qr_login_mismatch`: the wrong number; the session is now rejected.
  mismatch,

  /// `not_found`: unknown session or wrong scan token.
  notFound,

  /// `unauthenticated`: sign in to the app again (e.g. after a revocation).
  unauthenticated,

  /// No connection.
  network,
  unknown,
}

QrLoginErrorCode qrLoginErrorCodeOf(String code) => switch (code) {
  'qr_login_not_allowed' => QrLoginErrorCode.notAllowed,
  'qr_login_expired' => QrLoginErrorCode.expired,
  'qr_login_used' => QrLoginErrorCode.used,
  'qr_login_mismatch' => QrLoginErrorCode.mismatch,
  'not_found' => QrLoginErrorCode.notFound,
  'unauthenticated' => QrLoginErrorCode.unauthenticated,
  'network' => QrLoginErrorCode.network,
  _ => QrLoginErrorCode.unknown,
};

class QrLoginError implements Exception {
  const QrLoginError(this.code);
  final QrLoginErrorCode code;

  /// A mismatch, an expiry or a used code cannot be retried with this QR.
  bool get isFinal =>
      code == QrLoginErrorCode.mismatch ||
      code == QrLoginErrorCode.expired ||
      code == QrLoginErrorCode.used;

  @override
  String toString() => 'QrLoginError(${code.name})';
}
