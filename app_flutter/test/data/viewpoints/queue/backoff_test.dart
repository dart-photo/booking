// test/data/viewpoints/queue/backoff_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/viewpoints/queue/backoff.dart';

void main() {
  test('attempts 0 waits 2.5 to 5 s', () {
    expect(nextDelay(0, 0), const Duration(milliseconds: 2500));
    expect(nextDelay(0, 1), const Duration(seconds: 5));
  });

  test('attempts 3 waits 20 to 40 s', () {
    expect(nextDelay(3, 0), const Duration(seconds: 20));
    expect(nextDelay(3, 1), const Duration(seconds: 40));
  });

  test('attempts 10 is capped at 300 to 600 s', () {
    expect(nextDelay(10, 0), const Duration(seconds: 300));
    expect(nextDelay(10, 1), const Duration(seconds: 600));
    expect(nextDelay(80, 1), const Duration(seconds: 600));
  });
}
