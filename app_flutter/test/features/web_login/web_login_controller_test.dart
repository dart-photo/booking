// S09.04 controller (#436): one approval in flight, picks only from the
// offered numbers, a mismatch is final.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/qr_login/qr_login.dart';
import 'package:photobooking/data/qr_login/qr_login_providers.dart';
import 'package:photobooking/features/web_login/web_login_controller.dart';

import '../../support/fake_qr_login_repository.dart';

final _payload = QrLoginPayload(
  sessionId: '01JABCDEFGHJKMNPQRSTVWXYZ0',
  scanToken: 'a' * 43,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(ProviderContainer, FakeQrLoginRepository)> ready() async {
    final repo = FakeQrLoginRepository();
    final c = ProviderContainer(
      overrides: [qrLoginRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(c.dispose);
    final sub = c.listen(webLoginControllerProvider(_payload), (_, _) {});
    addTearDown(sub.close);
    expect(sub.read().phase, WebLoginPhase.loading);
    await pumpEventQueue();
    expect(sub.read().phase, WebLoginPhase.ready);
    return (c, repo);
  }

  test('confirm twice while in flight approves once', () async {
    final (c, repo) = await ready();
    repo.approveGate = Completer<void>();
    final ctl = c.read(webLoginControllerProvider(_payload).notifier);
    ctl.pick('42');
    final first = ctl.confirm();
    final second = ctl.confirm();
    repo.approveGate!.complete();
    await Future.wait([first, second]);
    expect(repo.calls.where((x) => x.startsWith('approve')).length, 1);
    expect(
      c.read(webLoginControllerProvider(_payload)).phase,
      WebLoginPhase.done,
    );
  });

  test('confirm without a pick does nothing; foreign picks are ignored', () async {
    final (c, repo) = await ready();
    final ctl = c.read(webLoginControllerProvider(_payload).notifier);
    await ctl.confirm();
    ctl.pick('99');
    expect(c.read(webLoginControllerProvider(_payload)).picked, isNull);
    await ctl.confirm();
    expect(repo.calls, ['scan ${_payload.sessionId}']);
  });

  test('a mismatch is final: no second guess', () async {
    final (c, repo) = await ready();
    final ctl = c.read(webLoginControllerProvider(_payload).notifier);
    ctl.pick('17');
    await ctl.confirm();
    final s = c.read(webLoginControllerProvider(_payload));
    expect(s.phase, WebLoginPhase.failed);
    expect(s.error, QrLoginErrorCode.mismatch);
    ctl.pick('42');
    await ctl.confirm();
    expect(repo.calls.where((x) => x.startsWith('approve')).length, 1);
  });
}
