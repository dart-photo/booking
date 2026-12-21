import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/features/booking/booking_features.dart';

void main() {
  group('BookingFeatures & nowTickerProvider', () {
    test('chat, reschedule and review are on by default', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final features = container.read(bookingFeaturesProvider);
      expect(features.chat, isTrue);
      expect(features.reschedule, isTrue);
      expect(features.review, isTrue);
    });

    testWidgets(
      'nowTickerProvider emits the clock now and again after each period',
      (tester) async {
        var currentTime = DateTime.utc(2026, 10, 10, 10, 0);
        final container = ProviderContainer(
          overrides: [
            clockProvider.overrideWithValue(() => currentTime),
          ],
        );

        final emissions = <DateTime>[];
        final sub = container.listen(
          nowTickerProvider(const Duration(milliseconds: 50)),
          (_, next) {
            if (next.hasValue) {
              emissions.add(next.value!);
            }
          },
        );

        // Initial emission
        await tester.pump(Duration.zero);
        expect(emissions.length, 1);
        expect(emissions.first, currentTime);

        // Advance period
        currentTime = currentTime.add(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));
        expect(emissions.length, 2);
        expect(emissions.last, currentTime);

        // Advance another period
        currentTime = currentTime.add(const Duration(milliseconds: 50));
        await tester.pump(const Duration(milliseconds: 50));
        expect(emissions.length, 3);
        expect(emissions.last, currentTime);

        // Clean up before test finishes to ensure no pending timer
        sub.close();
        container.dispose();
        await tester.pump(Duration.zero);
      },
    );
    testWidgets(
      'nowTickerProvider stops while the app is hidden and reads now again on return (#79)',
      (tester) async {
        var currentTime = DateTime.utc(2026, 10, 10, 10, 0);
        final container = ProviderContainer(
          overrides: [clockProvider.overrideWithValue(() => currentTime)],
        );
        final emissions = <DateTime>[];
        final sub = container.listen(
          nowTickerProvider(const Duration(seconds: 1)),
          (_, next) {
            if (next.hasValue) emissions.add(next.value!);
          },
        );
        await tester.pump(Duration.zero);
        expect(emissions, hasLength(1));

        Future<void> lifecycle(String state) async {
          await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
            'flutter/lifecycle',
            const StringCodec().encodeMessage('AppLifecycleState.$state'),
            (_) {},
          );
          await tester.pump();
        }

        // The customer leaves for the bank app for 15 minutes.
        await lifecycle('inactive');
        await lifecycle('hidden');
        await lifecycle('paused');
        final hidden = emissions.length;
        currentTime = currentTime.add(const Duration(minutes: 15));
        await tester.pump(const Duration(minutes: 15));
        expect(emissions, hasLength(hidden), reason: 'no tick in background');

        await lifecycle('hidden');
        await lifecycle('inactive');
        await lifecycle('resumed');
        expect(emissions.last, currentTime, reason: 'one fresh now on return');
        final back = emissions.length;
        currentTime = currentTime.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(emissions, hasLength(back + 1));

        sub.close();
        container.dispose();
        await tester.pump(Duration.zero);
      },
    );
  });
}
