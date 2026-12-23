// lib/data/qr_login/http_qr_login_repository.dart
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/qr_login/qr_login.dart';
import 'package:photobooking/data/qr_login/qr_login_repository.dart';

/// [QrLoginRepository] over the booking-be API (#436). The three calls need
/// the Firebase ID token and App Check, which [ApiClient] sends. They carry
/// no `Idempotency-Key`: the server makes scan and reject idempotent for the
/// account that scanned, and an approval happens once. The scan token is the
/// only secret sent; nothing here logs it.
class HttpQrLoginRepository implements QrLoginRepository {
  HttpQrLoginRepository(this._api);
  final ApiClient _api;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on QrLoginError {
      rethrow;
    } on ApiException catch (e) {
      throw QrLoginError(qrLoginErrorCodeOf(e.code));
    } on SocketException {
      throw const QrLoginError(QrLoginErrorCode.network);
    } on http.ClientException {
      throw const QrLoginError(QrLoginErrorCode.network);
    } on TimeoutException {
      throw const QrLoginError(QrLoginErrorCode.network);
    } on TypeError {
      // A body that does not match the contract.
      throw const QrLoginError(QrLoginErrorCode.unknown);
    } on FormatException {
      throw const QrLoginError(QrLoginErrorCode.unknown);
    }
  }

  @override
  Future<QrLoginPreview> scan(QrLoginPayload payload) => _guard(() async {
    final json = await _api.post(ApiPaths.qrLoginScan(payload.sessionId), {
      'scanToken': payload.scanToken,
    });
    if (json is! Map<String, Object?>) {
      throw const QrLoginError(QrLoginErrorCode.unknown);
    }
    return QrLoginPreview.fromJson(json);
  });

  @override
  Future<void> approve(QrLoginPayload payload, String matchCode) =>
      _guard(() async {
        await _api.post(ApiPaths.qrLoginApprove(payload.sessionId), {
          'scanToken': payload.scanToken,
          'matchCode': matchCode,
        });
      });

  @override
  Future<void> reject(QrLoginPayload payload) => _guard(() async {
    await _api.post(ApiPaths.qrLoginReject(payload.sessionId), {
      'scanToken': payload.scanToken,
    });
  });
}
