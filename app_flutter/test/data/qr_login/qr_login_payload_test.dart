// test/data/qr_login/qr_login_payload_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/qr_login/qr_login.dart';

void main() {
  const id = '01JABCDEFGHJKMNPQRSTVWXYZ0';
  final token = 'a' * 43;

  test('parses the login QR', () {
    final p = QrLoginPayload.tryParse(
      'dartbooking://qr-login?v=1&s=$id&t=$token',
    );
    expect(p, isNotNull);
    expect(p!.sessionId, id);
    expect(p.scanToken, token);
  });

  test('accepts base64url tokens with - and _', () {
    final t = '${'A-_z' * 10}abc';
    expect(t.length, 43);
    final p = QrLoginPayload.tryParse('dartbooking://qr-login?v=1&s=$id&t=$t');
    expect(p?.scanToken, t);
  });

  test('refuses other codes', () {
    for (final raw in [
      '',
      'ABCD1234',
      'VE-AB12-1231',
      'https://evil.test/qr-login?v=1&s=$id&t=$token',
      'dartbooking://qr-login?v=2&s=$id&t=$token',
      'dartbooking://qr-login?v=1&s=$id&t=$token&x=1',
      'dartbooking://qr-login?v=1&s=bad&t=$token',
      'dartbooking://qr-login?v=1&s=$id&t=short',
      'dartbooking://qr-login?v=1&s=$id&t=%20$token',
      'dartbooking://qr-login?v=1&v=1&s=$id&t=$token',
      'dartbooking://qr-login?v=1&s=${id.toLowerCase()}&t=$token',
      'dartbooking://qr-login?v=1&s=01JABCDEFGHJKMNPQRSTVWXYZI&t=$token',
      'dartbooking://qr-login?v=1&s=$id&t=$token${'a' * 200}',
      'dartbooking://qr-loginx?v=1&s=$id&t=$token',
      'DARTBOOKING://qr-login?v=1&s=$id&t=$token',
    ]) {
      expect(QrLoginPayload.tryParse(raw), isNull, reason: raw);
    }
  });

  test('payloads with the same fields are equal', () {
    expect(
      QrLoginPayload(sessionId: id, scanToken: token),
      QrLoginPayload(sessionId: id, scanToken: token),
    );
  });

  test('QrLoginPreview.fromJson reads the contract fields as UTC', () {
    final p = QrLoginPreview.fromJson({
      'sessionId': id,
      'deviceLabel': 'Chrome · macOS',
      'ipHint': '113.161.*.*',
      'createdAt': '2026-12-23T02:41:00.000Z',
      'expiresAt': '2026-12-23T02:44:00.000Z',
      'matchChoices': ['17', '42', '88'],
      'accountKind': 'staff_and_studio_owner',
    });
    expect(p.sessionId, id);
    expect(p.deviceLabel, 'Chrome · macOS');
    expect(p.ipHint, '113.161.*.*');
    expect(p.createdAt, DateTime.utc(2026, 12, 23, 2, 41));
    expect(p.createdAt.isUtc, isTrue);
    expect(p.expiresAt, DateTime.utc(2026, 12, 23, 2, 44));
    expect(p.matchChoices, ['17', '42', '88']);
    expect(p.accountKind, QrLoginAccountKind.staffAndStudioOwner);

    final nulls = QrLoginPreview.fromJson({
      'sessionId': id,
      'deviceLabel': null,
      'ipHint': null,
      'createdAt': '2026-12-23T02:41:00Z',
      'expiresAt': '2026-12-23T02:44:00Z',
      'matchChoices': ['01', '02', '03'],
      'accountKind': 'studio_owner',
    });
    expect(nulls.deviceLabel, isNull);
    expect(nulls.ipHint, isNull);
    expect(nulls.accountKind, QrLoginAccountKind.studioOwner);
  });

  test('error codes map from the API codes', () {
    expect(qrLoginErrorCodeOf('qr_login_not_allowed'), QrLoginErrorCode.notAllowed);
    expect(qrLoginErrorCodeOf('qr_login_expired'), QrLoginErrorCode.expired);
    expect(qrLoginErrorCodeOf('qr_login_used'), QrLoginErrorCode.used);
    expect(qrLoginErrorCodeOf('qr_login_mismatch'), QrLoginErrorCode.mismatch);
    expect(qrLoginErrorCodeOf('not_found'), QrLoginErrorCode.notFound);
    expect(qrLoginErrorCodeOf('unauthenticated'), QrLoginErrorCode.unauthenticated);
    expect(qrLoginErrorCodeOf('conflict'), QrLoginErrorCode.unknown);
    expect(qrLoginErrorCodeOf('whatever'), QrLoginErrorCode.unknown);
  });
}
