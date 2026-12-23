// S09.04 (#436): confirm a web dashboard sign-in. The repository is the fake;
// the sheet is opened from a stub screen, the way /scan opens it.
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/qr_login/qr_login.dart';
import 'package:photobooking/data/qr_login/qr_login_providers.dart';
import 'package:photobooking/features/web_login/web_login_sheet.dart';

import '../../support/fake_qr_login_repository.dart';
import '../../support/screen_host.dart';

final _payload = QrLoginPayload(
  sessionId: '01JABCDEFGHJKMNPQRSTVWXYZ0',
  scanToken: 'a' * 43,
);

class _Host {
  _Host([FakeQrLoginRepository? repo]) : repo = repo ?? FakeQrLoginRepository();
  final FakeQrLoginRepository repo;
  final List<bool> results = [];
  final List<String> haptics = [];

  Future<void> pump(WidgetTester tester, {bool settle = true}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add('${call.arguments}');
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(
      screenApp(
        overrides: [qrLoginRepositoryProvider.overrideWithValue(repo)],
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: TextButton(
                key: const Key('open'),
                onPressed: () async =>
                    results.add(await showWebLoginSheet(context, _payload)),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open')));
    if (settle) await _frames(tester);
  }
}

/// Bounded pumps: the skeleton and the button loader animate forever.
Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder get _confirm => find.byKey(const Key('web-login-confirm'));

bool _confirmEnabled(WidgetTester tester) {
  final button = find.descendant(
    of: _confirm,
    matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
  );
  return tester.widget<ButtonStyleButton>(button.first).onPressed != null;
}

void main() {
  testWidgets('(a) loading, then the device, IP, time and three numbers', (
    tester,
  ) async {
    final h = _Host()..repo.scanGate = Completer<void>();
    await h.pump(tester);
    expect(find.byKey(const Key('web-login-loading')), findsOneWidget);
    expect(find.text('Đăng nhập Web / Desktop'), findsOneWidget);
    expect(find.byKey(const Key('web-login-choice-42')), findsNothing);

    h.repo.scanGate!.complete();
    await _frames(tester);
    expect(find.byKey(const Key('web-login-loading')), findsNothing);
    expect(find.text('Chrome · macOS'), findsOneWidget);
    // 02:41 UTC is 09:41 in Vietnam.
    expect(find.text('IP 113.161.*.* · Lúc 09:41'), findsOneWidget);
    expect(
      find.text(
        'Chỉ xác nhận nếu chính bạn đang mở trang dashboard trên máy tính. '
        'Không quét mã do người khác gửi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Chọn số đang hiện trên máy tính'), findsOneWidget);
    for (final c in ['17', '42', '88']) {
      expect(find.byKey(Key('web-login-choice-$c')), findsOneWidget);
    }
    expect(find.bySemanticsLabel('42'), findsWidgets);
    expect(h.repo.calls, ['scan ${_payload.sessionId}']);
  });

  testWidgets('an unknown browser reads "Trình duyệt không rõ"', (
    tester,
  ) async {
    final repo = FakeQrLoginRepository();
    repo.preview = QrLoginPreview(
      sessionId: repo.preview.sessionId,
      createdAt: repo.preview.createdAt,
      expiresAt: repo.preview.expiresAt,
      matchChoices: repo.preview.matchChoices,
      accountKind: QrLoginAccountKind.studioOwner,
    );
    await _Host(repo).pump(tester);
    expect(find.text('Trình duyệt không rõ'), findsOneWidget);
    expect(find.text('Lúc 09:41'), findsOneWidget);
  });

  testWidgets('(b) confirm is disabled until a number is picked; '
      'then approves, shows the SnackBar and pops true', (tester) async {
    final h = _Host();
    await h.pump(tester);
    expect(_confirmEnabled(tester), isFalse);
    await tester.tap(_confirm);
    await _frames(tester, 2);
    expect(h.repo.calls, ['scan ${_payload.sessionId}']);

    await tester.tap(find.byKey(const Key('web-login-choice-42')));
    await _frames(tester, 2);
    expect(_confirmEnabled(tester), isTrue);
    await tester.tap(_confirm);
    await _frames(tester);

    expect(h.repo.calls.last, 'approve ${_payload.sessionId} 42');
    expect(h.results, [true]);
    expect(find.byKey(const Key('web-login-confirm')), findsNothing);
    expect(
      find.text('Đã xác nhận. Máy tính sẽ tự vào dashboard.'),
      findsOneWidget,
    );
    expect(h.haptics, contains('HapticFeedbackType.lightImpact'));
  });

  testWidgets('confirm sends once while the approval is on its way', (
    tester,
  ) async {
    final h = _Host()..repo.approveGate = Completer<void>();
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('web-login-choice-42')));
    await _frames(tester, 2);
    await tester.tap(_confirm);
    await _frames(tester, 2);
    await tester.tap(_confirm, warnIfMissed: false);
    await _frames(tester, 2);
    expect(
      h.repo.calls.where((c) => c.startsWith('approve')).length,
      1,
    );
    h.repo.approveGate!.complete();
    await _frames(tester);
    expect(h.results, [true]);
  });

  testWidgets('(c) a wrong number shows the mismatch and no confirm button', (
    tester,
  ) async {
    final h = _Host();
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('web-login-choice-17')));
    await _frames(tester, 2);
    await tester.tap(_confirm);
    await _frames(tester);

    expect(h.repo.calls.last, 'approve ${_payload.sessionId} 17');
    expect(h.repo.rejected, isTrue);
    expect(
      find.text(
        'Số không khớp nên yêu cầu đã bị huỷ. Tải lại mã trên máy tính.',
      ),
      findsOneWidget,
    );
    expect(_confirm, findsNothing);
    expect(find.byKey(const Key('web-login-choice-42')), findsNothing);
    // Only "Đóng" is left.
    await tester.tap(find.byKey(const Key('web-login-close')));
    await _frames(tester);
    expect(h.results, [false]);
  });

  testWidgets('(d) "Không phải tôi" rejects and closes the sheet', (
    tester,
  ) async {
    final h = _Host();
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('web-login-not-me')));
    await _frames(tester);
    expect(h.repo.calls.last, 'reject ${_payload.sessionId}');
    expect(h.repo.rejected, isTrue);
    expect(find.byKey(const Key('web-login-device')), findsNothing);
    expect(h.results, [false]);
    expect(find.text('Đã huỷ yêu cầu đăng nhập.'), findsOneWidget);
  });

  testWidgets('(e) not allowed from scan: the message and no numbers', (
    tester,
  ) async {
    final h = _Host(
      FakeQrLoginRepository(scanError: QrLoginErrorCode.notAllowed),
    );
    await h.pump(tester);
    expect(
      find.text(
        'Tài khoản này không đăng nhập được dashboard. '
        'Chỉ staff và chủ studio dùng được.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('web-login-choice-42')), findsNothing);
    expect(_confirm, findsNothing);
    expect(find.byKey(const Key('web-login-close')), findsOneWidget);
  });

  for (final (code, text) in [
    (QrLoginErrorCode.expired, 'Mã QR đã hết hạn. Tải lại mã trên máy tính rồi quét lại.'),
    (QrLoginErrorCode.notFound, 'Mã QR đã hết hạn. Tải lại mã trên máy tính rồi quét lại.'),
    (QrLoginErrorCode.used, 'Mã này đã được dùng.'),
    (QrLoginErrorCode.unauthenticated, 'Đăng nhập lại app rồi quét lại mã.'),
  ]) {
    testWidgets('scan ${code.name} reads "$text"', (tester) async {
      await _Host(FakeQrLoginRepository(scanError: code)).pump(tester);
      expect(find.text(text), findsOneWidget);
      expect(_confirm, findsNothing);
    });
  }

  testWidgets('offline scan offers Thử lại, which scans again', (
    tester,
  ) async {
    final h = _Host(FakeQrLoginRepository(scanError: QrLoginErrorCode.network));
    await h.pump(tester);
    expect(
      find.text('Không có kết nối. Kiểm tra mạng rồi thử lại.'),
      findsOneWidget,
    );
    h.repo.scanError = null;
    await tester.tap(find.byKey(const Key('web-login-retry')));
    await _frames(tester);
    expect(find.byKey(const Key('web-login-choice-42')), findsOneWidget);
    expect(h.repo.calls, [
      'scan ${_payload.sessionId}',
      'scan ${_payload.sessionId}',
    ]);
  });

  testWidgets('offline approval keeps the pick for another try', (
    tester,
  ) async {
    final h = _Host(
      FakeQrLoginRepository(approveError: QrLoginErrorCode.network),
    );
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('web-login-choice-42')));
    await _frames(tester, 2);
    await tester.tap(_confirm);
    await _frames(tester);
    expect(find.byKey(const Key('web-login-offline')), findsOneWidget);
    expect(_confirmEnabled(tester), isTrue);
    h.repo.approveError = null;
    await tester.tap(_confirm);
    await _frames(tester);
    expect(h.results, [true]);
  });

  testWidgets('(f) exactly one primary button; "Không phải tôi" is a text '
      'button', (tester) async {
    final handle = tester.ensureSemantics();
    final h = _Host();
    await h.pump(tester);
    expect(find.byType(FilledButton), findsOneWidget);
    expect(
      find.descendant(of: _confirm, matching: find.byType(FilledButton)),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('web-login-not-me')),
        matching: find.byType(TextButton),
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('Xác nhận đăng nhập'), findsOneWidget);
    handle.dispose();
  });
}
