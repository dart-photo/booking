import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/passes/pass_providers.dart';
import 'package:photobooking/data/passes/pass_repository.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_pass_repository.dart';

void main() {
  group('pass codes', () {
    test('normalizePassCode uppercases and strips VE- and dashes', () {
      expect(normalizePassCode('ve-7f3k-2qab'), '7F3K2QAB');
      expect(normalizePassCode('7F3K2QAB'), '7F3K2QAB');
      expect(normalizePassCode(' VE-7F3K-2QAB '), '7F3K2QAB');
      // O, I, L, U, 0, 1 are not in the alphabet.
      expect(normalizePassCode('VE-7F3K-2QA0'), isNull);
      expect(normalizePassCode('VE-7F3K'), isNull);
      expect(passDisplay('7F3K2QAB'), 'VE-7F3K-2QAB');
    });
  });

  group('myPassProvider', () {
    test('myPassProvider caches the code in prefs and serves it when the stream errors', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final passes = FakePassRepository();
      const ref = PassRef.booking('b1');

      final online = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          passRepositoryProvider.overrideWithValue(passes),
        ],
      );
      passes.setBookingPass('b1', '7F3K2QAB');
      final sub = online.listen(myPassProvider(ref), (_, _) {});
      expect(await online.read(myPassProvider(ref).future), '7F3K2QAB');
      expect(prefs.getString('pass.b1'), '7F3K2QAB');
      sub.close();
      online.dispose();

      // Offline: the stream fails, the cached code still draws the QR.
      passes.failWith = StateError('offline');
      final offline = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          passRepositoryProvider.overrideWithValue(passes),
        ],
      );
      addTearDown(offline.dispose);
      final values = <AsyncValue<String?>>[];
      offline.listen(
        myPassProvider(ref),
        (_, next) => values.add(next),
        fireImmediately: true,
      );
      await pumpEventQueue();
      expect(values.last.hasError, isFalse);
      expect(values.last.value, '7F3K2QAB');
    });

    test('without a cached code the error comes through', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final passes = FakePassRepository()..failWith = StateError('offline');
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          passRepositoryProvider.overrideWithValue(passes),
        ],
      );
      addTearDown(c.dispose);
      const ref = PassRef.registration('e1', 'r1');
      c.listen(myPassProvider(ref), (_, _) {});
      await pumpEventQueue();
      expect(c.read(myPassProvider(ref)).hasError, isTrue);
    });

    test('a pass that is gone clears the cache', () async {
      SharedPreferences.setMockInitialValues({'pass.r1': '7F3K2QAB'});
      final prefs = await SharedPreferences.getInstance();
      final passes = FakePassRepository();
      final c = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          passRepositoryProvider.overrideWithValue(passes),
        ],
      );
      addTearDown(c.dispose);
      const ref = PassRef.registration('e1', 'r1');
      c.listen(myPassProvider(ref), (_, _) {});
      await pumpEventQueue();
      expect(c.read(myPassProvider(ref)).value, isNull);
      expect(prefs.getString('pass.r1'), isNull);
    });
  });
}
