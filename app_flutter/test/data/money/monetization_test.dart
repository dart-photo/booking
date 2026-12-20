import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/money/money_providers.dart';
import 'package:photobooking/data/money/monetization.dart';
import 'package:photobooking/data/verification/verification.dart';
import 'package:photobooking/data/verification/verification_providers.dart';

import '../../support/test_config.dart';

void main() {
  group('Monetization.parse', () {
    test('parsing a missing block reads launch defaults', () {
      for (final raw in [null, 'x', 3, <Object?>[], <String, Object?>{}]) {
        expect(Monetization.parse(raw), Monetization.launch, reason: '$raw');
      }
      expect(Monetization.launch.enabled, isFalse);
      expect(Monetization.launch.freeBookingsPerAccount, 3);
      expect(Monetization.launch.verificationFeeRequired, isFalse);
      expect(Monetization.launch.platformFeeBp, 0);
    });

    test('reads each field and ignores out-of-range or mistyped ones', () {
      final m = Monetization.parse({
        'enabled': true,
        'freeBookingsPerAccount': 5,
        'verificationFeeRequired': true,
        'platformFeeBp': 700,
      });
      expect(m.enabled, isTrue);
      expect(m.freeBookingsPerAccount, 5);
      expect(m.platformFeeBp, 700);
      expect(m.feeRequired, isTrue);

      final bad = Monetization.parse({
        'enabled': 'yes',
        'freeBookingsPerAccount': -1,
        'verificationFeeRequired': 1,
        'platformFeeBp': 10001,
      });
      expect(bad, Monetization.launch);
      expect(
        Monetization.parse({'freeBookingsPerAccount': 1001})
            .freeBookingsPerAccount,
        3,
      );
    });

    test('the verification fee is off while enabled is false', () {
      final m = Monetization.parse({
        'enabled': false,
        'verificationFeeRequired': true,
      });
      expect(m.verificationFeeRequired, isTrue);
      expect(m.feeRequired, isFalse);
    });
  });

  group('providers', () {
    test('the config snapshot (no block) reads launch defaults', () {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      expect(c.read(monetizationProvider), Monetization.launch);
      expect(c.read(verificationFeeRequiredProvider), isFalse);
    });

    test('verification flow skips the fee step when verificationFeeRequired is false', () {
      useEditedConfig(
        (j) => j['monetization'] = {
          'enabled': true,
          'freeBookingsPerAccount': 3,
          'verificationFeeRequired': false,
          'platformFeeBp': 700,
        },
      );
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final fee = c.read(verificationFeeRequiredProvider);
      expect(fee, isFalse);
      final steps = VerificationState.initial(
        VerificationKind.individual,
        feeRequired: fee,
      ).requiredSteps;
      expect(steps, isNot(contains(VerifyStep.fee)));
    });

    test('flag enabled shows the fee again', () {
      useEditedConfig(
        (j) => j['monetization'] = {
          'enabled': true,
          'freeBookingsPerAccount': 3,
          'verificationFeeRequired': true,
          'platformFeeBp': 700,
        },
      );
      final c = ProviderContainer();
      addTearDown(c.dispose);
      final fee = c.read(verificationFeeRequiredProvider);
      expect(fee, isTrue);
      expect(
        VerificationState.initial(
          VerificationKind.individual,
          feeRequired: fee,
        ).requiredSteps,
        contains(VerifyStep.fee),
      );
    });
  });
}
