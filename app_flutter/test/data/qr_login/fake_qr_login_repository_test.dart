// test/data/qr_login/fake_qr_login_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/qr_login/qr_login.dart';

import '../../support/fake_qr_login_repository.dart';

void main() {
  final payload = QrLoginPayload(
    sessionId: '01JABCDEFGHJKMNPQRSTVWXYZ0',
    scanToken: 'a' * 43,
  );
  Matcher err(QrLoginErrorCode c) =>
      throwsA(isA<QrLoginError>().having((e) => e.code, 'code', c));

  test('a wrong number rejects; the session cannot be approved after', () async {
    final repo = FakeQrLoginRepository();
    await repo.scan(payload);
    await expectLater(repo.approve(payload, '17'), err(QrLoginErrorCode.mismatch));
    expect(repo.rejected, isTrue);
    await expectLater(repo.approve(payload, '42'), err(QrLoginErrorCode.expired));
  });

  test('approving twice is used', () async {
    final repo = FakeQrLoginRepository();
    await repo.approve(payload, '42');
    expect(repo.approved, isTrue);
    await expectLater(repo.approve(payload, '42'), err(QrLoginErrorCode.used));
    expect(repo.calls, [
      'approve ${payload.sessionId} 42',
      'approve ${payload.sessionId} 42',
    ]);
  });

  test('configured errors are thrown', () async {
    final repo = FakeQrLoginRepository(scanError: QrLoginErrorCode.notAllowed);
    await expectLater(repo.scan(payload), err(QrLoginErrorCode.notAllowed));
  });
}
