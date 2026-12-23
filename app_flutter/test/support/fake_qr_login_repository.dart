// test/support/fake_qr_login_repository.dart
import 'dart:async';

import 'package:photobooking/data/qr_login/qr_login.dart';
import 'package:photobooking/data/qr_login/qr_login_repository.dart';

/// An in-memory [QrLoginRepository] that follows the server rules the sheet
/// relies on: a wrong number rejects the session (mismatch, then expired),
/// a second approval is `used`, a rejected session cannot be approved.
class FakeQrLoginRepository implements QrLoginRepository {
  FakeQrLoginRepository({
    QrLoginPreview? preview,
    this.matchCode = '42',
    this.scanError,
    this.approveError,
    this.rejectError,
  }) : preview =
           preview ??
           QrLoginPreview(
             sessionId: '01JABCDEFGHJKMNPQRSTVWXYZ0',
             deviceLabel: 'Chrome · macOS',
             ipHint: '113.161.*.*',
             createdAt: DateTime.utc(2026, 12, 23, 2, 41),
             expiresAt: DateTime.utc(2026, 12, 23, 2, 44),
             matchChoices: const ['17', '42', '88'],
             accountKind: QrLoginAccountKind.staff,
           );

  QrLoginPreview preview;
  String matchCode;
  QrLoginErrorCode? scanError;
  QrLoginErrorCode? approveError;
  QrLoginErrorCode? rejectError;

  /// When set, `scan` waits for it (to see the loading state).
  Completer<void>? scanGate;

  /// When set, `approve` waits for it (to see the submitting state).
  Completer<void>? approveGate;

  /// Every call, e.g. `scan 01J…`, `approve 01J… 42`, `reject 01J…`.
  final List<String> calls = [];

  bool approved = false;
  bool rejected = false;

  @override
  Future<QrLoginPreview> scan(QrLoginPayload payload) async {
    calls.add('scan ${payload.sessionId}');
    await scanGate?.future;
    if (scanError != null) throw QrLoginError(scanError!);
    if (rejected) throw const QrLoginError(QrLoginErrorCode.expired);
    if (approved) throw const QrLoginError(QrLoginErrorCode.used);
    return preview;
  }

  @override
  Future<void> approve(QrLoginPayload payload, String code) async {
    calls.add('approve ${payload.sessionId} $code');
    await approveGate?.future;
    if (approveError != null) throw QrLoginError(approveError!);
    if (rejected) throw const QrLoginError(QrLoginErrorCode.expired);
    if (approved) throw const QrLoginError(QrLoginErrorCode.used);
    if (code != matchCode) {
      rejected = true;
      throw const QrLoginError(QrLoginErrorCode.mismatch);
    }
    approved = true;
  }

  @override
  Future<void> reject(QrLoginPayload payload) async {
    calls.add('reject ${payload.sessionId}');
    if (rejectError != null) throw QrLoginError(rejectError!);
    if (approved) throw const QrLoginError(QrLoginErrorCode.used);
    rejected = true;
  }
}
