// test/data/qr_login/http_qr_login_repository_test.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/app_check/app_check_token_source.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/qr_login/http_qr_login_repository.dart';
import 'package:photobooking/data/qr_login/qr_login.dart';

import '../http/mock_api.dart';

const _id = '01JABCDEFGHJKMNPQRSTVWXYZ0';
final _token = 'a' * 43;
final _payload = QrLoginPayload(sessionId: _id, scanToken: _token);

Map<String, Object?> _preview() => {
  'sessionId': _id,
  'deviceLabel': 'Chrome · macOS',
  'ipHint': '113.161.*.*',
  'createdAt': '2026-12-23T02:41:00.000Z',
  'expiresAt': '2026-12-23T02:44:00.000Z',
  'matchChoices': ['17', '42', '88'],
  'accountKind': 'staff',
};

ApiClient _throwingApi(Object error) => ApiClient(
  baseUrl: Uri.parse('http://api.test'),
  tokens: const StaticIdTokenSource('t0'),
  appCheck: const NoAppCheckTokenSource(),
  client: MockClient((_) async => throw error),
);

void main() {
  test('scan posts the scan token and parses the preview', () async {
    final mock = MockApi({
      'POST /v1/auth/qr-sessions/$_id/scan': (_) => (200, _preview()),
    });
    final repo = HttpQrLoginRepository(mock.api());

    final p = await repo.scan(_payload);

    expect(mock.calls, ['POST /v1/auth/qr-sessions/$_id/scan']);
    final req = mock.requests.single;
    expect(jsonDecode(req.body), {'scanToken': _token});
    expect(req.headers['authorization'], 'Bearer t0');
    // The server makes these idempotent for the scanner: no key needed.
    expect(req.headers.containsKey('idempotency-key'), isFalse);
    expect(p.deviceLabel, 'Chrome · macOS');
    expect(p.ipHint, '113.161.*.*');
    expect(p.matchChoices, ['17', '42', '88']);
    expect(p.accountKind, QrLoginAccountKind.staff);
  });

  test('approve posts the scan token and the picked number', () async {
    final mock = MockApi({
      'POST /v1/auth/qr-sessions/$_id/approve': (_) => (204, null),
    });
    await HttpQrLoginRepository(mock.api()).approve(_payload, '42');
    expect(mock.calls, ['POST /v1/auth/qr-sessions/$_id/approve']);
    expect(jsonDecode(mock.requests.single.body), {
      'scanToken': _token,
      'matchCode': '42',
    });
    expect(
      mock.requests.single.headers.containsKey('idempotency-key'),
      isFalse,
    );
  });

  test('reject posts the scan token', () async {
    final mock = MockApi({
      'POST /v1/auth/qr-sessions/$_id/reject': (_) => (204, null),
    });
    await HttpQrLoginRepository(mock.api()).reject(_payload);
    expect(mock.calls, ['POST /v1/auth/qr-sessions/$_id/reject']);
    expect(jsonDecode(mock.requests.single.body), {'scanToken': _token});
  });

  group('maps API errors', () {
    const cases = {
      (403, 'qr_login_not_allowed'): QrLoginErrorCode.notAllowed,
      (410, 'qr_login_expired'): QrLoginErrorCode.expired,
      (409, 'qr_login_used'): QrLoginErrorCode.used,
      (422, 'qr_login_mismatch'): QrLoginErrorCode.mismatch,
      (404, 'not_found'): QrLoginErrorCode.notFound,
      (401, 'unauthenticated'): QrLoginErrorCode.unauthenticated,
      (409, 'conflict'): QrLoginErrorCode.unknown,
      (429, 'resource_exhausted'): QrLoginErrorCode.unknown,
    };
    cases.forEach((call, code) {
      final (status, apiCode) = call;
      test('$apiCode → ${code.name}', () async {
        final mock = MockApi({
          'POST /v1/auth/qr-sessions/$_id/scan': (_) =>
              (status, apiError(apiCode)),
          'POST /v1/auth/qr-sessions/$_id/approve': (_) =>
              (status, apiError(apiCode)),
          'POST /v1/auth/qr-sessions/$_id/reject': (_) =>
              (status, apiError(apiCode)),
        });
        final repo = HttpQrLoginRepository(mock.api());
        final matcher = isA<QrLoginError>().having((e) => e.code, 'code', code);
        await expectLater(repo.scan(_payload), throwsA(matcher));
        await expectLater(repo.approve(_payload, '42'), throwsA(matcher));
        await expectLater(repo.reject(_payload), throwsA(matcher));
      });
    });
  });

  test('a socket error, a client error or a timeout is network', () async {
    for (final error in [
      const SocketException('down'),
      http.ClientException('down'),
      TimeoutException('slow'),
    ]) {
      final repo = HttpQrLoginRepository(_throwingApi(error));
      await expectLater(
        repo.scan(_payload),
        throwsA(
          isA<QrLoginError>().having(
            (e) => e.code,
            'code',
            QrLoginErrorCode.network,
          ),
        ),
        reason: '$error',
      );
    }
  });

  test('a malformed preview is unknown, not a crash', () async {
    final mock = MockApi({
      'POST /v1/auth/qr-sessions/$_id/scan': (_) => (200, {'sessionId': _id}),
    });
    await expectLater(
      HttpQrLoginRepository(mock.api()).scan(_payload),
      throwsA(
        isA<QrLoginError>().having(
          (e) => e.code,
          'code',
          QrLoginErrorCode.unknown,
        ),
      ),
    );
  });
}
