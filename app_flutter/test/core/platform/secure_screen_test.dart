import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = PlatformSecureScreen.channel;
  late List<Object?> sent;

  setUp(() {
    sent = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'setSecure');
      sent.add(call.arguments);
      return null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('on with the first holder, off with the last', () async {
    final screen = PlatformSecureScreen();
    await screen.acquire();
    await screen.release();
    expect(sent, [true, false]);
  });

  test(
    'going from one protected screen to the next never switches it off',
    () async {
      final screen = PlatformSecureScreen();
      await screen.acquire();
      await screen.acquire(); // the next screen is built first
      await screen.release(); // then the old one is disposed
      expect(sent, [true]);
      await screen.release();
      expect(sent, [true, false]);
    },
  );

  test('a platform without a handler is not an error', () async {
    messenger.setMockMethodCallHandler(channel, null);
    final screen = PlatformSecureScreen();
    await screen.acquire();
    await screen.release();
  });
}
