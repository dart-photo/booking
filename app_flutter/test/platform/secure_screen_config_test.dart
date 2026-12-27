import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';

String _code(String path) =>
    File(path)
        .readAsLinesSync()
        .where((line) => !line.trimLeft().startsWith(RegExp(r'//|/\*|\*')))
        .join('\n');

/// The native half of SecureScreen has no unit tests of its own; this keeps
/// it wired to the Dart half.
void main() {
  final channel = PlatformSecureScreen.channel.name;

  test('Android sets and clears FLAG_SECURE on the channel only', () {
    final kotlin = _code(
      'android/app/src/main/kotlin/com/thanhbk/photobooking/MainActivity.kt',
    );
    expect(kotlin, contains('"$channel"'));
    expect(kotlin, contains('"setSecure"'));
    expect(
      kotlin,
      contains('window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)'),
    );
    expect(
      kotlin,
      contains('window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)'),
    );
    // Once on, once off: customer screens stay free to be captured.
    expect('FLAG_SECURE'.allMatches(kotlin), hasLength(2));
  });

  test('iOS covers a secure screen while the scene is not active', () {
    final app = _code('ios/Runner/AppDelegate.swift');
    expect(app, contains('"$channel"'));
    expect(app, contains('"setSecure"'));
    expect(app, contains('SceneDelegate.isSecure ='));

    final scene = _code('ios/Runner/SceneDelegate.swift');
    expect(scene, contains('guard SceneDelegate.isSecure'));
    String body(String method) => RegExp(
      'func $method\\(.*?\\n  }',
      dotAll: true,
    ).firstMatch(scene)!.group(0)!;
    for (final method in ['sceneWillResignActive', 'sceneDidEnterBackground']) {
      expect(body(method), contains('showCover()'));
      expect(body(method), contains('super.$method(scene)'));
    }
    expect(body('sceneDidBecomeActive'), contains('removeFromSuperview()'));
    expect(
      body('sceneDidBecomeActive'),
      contains('super.sceneDidBecomeActive(scene)'),
    );
  });
}
