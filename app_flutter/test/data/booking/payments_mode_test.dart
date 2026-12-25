import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/payments_mode.dart';

void main() {
  group('fakePaymentsAllowed', () {
    test('release builds never allow fake payments', () {
      expect(fakePaymentsAllowed(release: true, realFlag: false), isFalse);
      expect(fakePaymentsAllowed(release: true, realFlag: true), isFalse);
    });
    test('debug/profile builds allow them unless REAL_PAYMENTS is set', () {
      expect(fakePaymentsAllowed(release: false, realFlag: false), isTrue);
      expect(fakePaymentsAllowed(release: false, realFlag: true), isFalse);
    });
  });

  test('realPaymentsProvider is the inverse of kFakePaymentsAllowed', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(realPaymentsProvider), !kFakePaymentsAllowed);
    // flutter test runs in debug without defines: fake mode.
    expect(kFakePaymentsAllowed, isTrue);
  });
}
