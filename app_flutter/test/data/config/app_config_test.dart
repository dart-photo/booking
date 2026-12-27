import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/config/app_config.dart';

import '../../support/test_config.dart';

void main() {
  test('parses the contract snapshot', () {
    final c = snapshotConfig();
    expect(c.version, 1);
    expect(c.banks, hasLength(20));
    expect(c.banks.first.bin, '970436');
    expect(c.areas, hasLength(12));
    expect(c.taxonomy.keys, unorderedEquals(AppConfig.taxonomyGroups));
    expect(c.taxonomyGroup('specialties'), hasLength(14));
    expect(c.money.upfrontPercent, 100);
    expect(c.money.paymentMethods, ['bank_qr', 'momo', 'zalopay']);
    expect(c.payoutAccount.accountNumberMax, 20);
    expect(c.uploadPurposes.map((p) => p.code), contains('avatar'));
  });

  test('round-trips through toJson', () {
    final c = snapshotConfig();
    expect(AppConfig.fromJson(c.toJson()), c);
  });

  test('empty taxonomy and empty areas are valid', () {
    final json = snapshotConfigJson()
      ..['areas'] = []
      ..['taxonomy'] = {for (final g in AppConfig.taxonomyGroups) g: []};
    final c = AppConfig.fromJson(json);
    expect(c.areas, isEmpty);
    expect(c.taxonomyGroup('styles'), isEmpty);
  });

  test('missing upload section gives no purposes', () {
    final c = AppConfig.fromJson(snapshotConfigJson()..remove('upload'));
    expect(c.uploadPurposes, isEmpty);
  });

  test(
    'unknown top-level sections land in extra and section() returns them',
    () {
      final c = AppConfig.fromJson(
        snapshotConfigJson()..['monetization'] = {'enabled': false},
      );
      expect(c.section('monetization'), {'enabled': false});
      expect(c.extra.keys, ['monetization']);
      expect(c.toJson()['monetization'], {'enabled': false});
    },
  );

  test('backgroundLocation is off unless the server says true', () {
    AppConfig of(Object? section) => AppConfig.fromJson(
      snapshotConfigJson()..['backgroundLocation'] = section,
    );
    expect(
      of({'android': true, 'ios': false}).backgroundLocation,
      const BackgroundLocationFlags(android: true),
    );
    for (final section in <Object?>[
      null,
      true,
      {'android': 'true', 'ios': 1},
    ]) {
      expect(
        of(section).backgroundLocation,
        const BackgroundLocationFlags(),
        reason: '$section',
      );
    }
    // An older server, or a config cached before the section existed.
    expect(
      AppConfig.fromJson(
        snapshotConfigJson()..remove('backgroundLocation'),
      ).backgroundLocation,
      const BackgroundLocationFlags(),
    );
  });

  test('version 2 is a FormatException', () {
    expect(
      () => AppConfig.fromJson(snapshotConfigJson()..['version'] = 2),
      throwsFormatException,
    );
  });

  test('a missing banks key is a FormatException', () {
    expect(
      () => AppConfig.fromJson(snapshotConfigJson()..remove('banks')),
      throwsFormatException,
    );
  });

  test('a missing core section is a FormatException', () {
    for (final key in ['payoutAccount', 'areas', 'taxonomy', 'money']) {
      expect(
        () => AppConfig.fromJson(snapshotConfigJson()..remove(key)),
        throwsFormatException,
        reason: key,
      );
    }
  });

  test('a bank without a bin is a FormatException', () {
    final json = snapshotConfigJson();
    final banks = json['banks']! as List;
    (banks.first as Map).remove('bin');
    expect(() => AppConfig.fromJson(json), throwsFormatException);
  });

  test('a body that is not an object is a FormatException', () {
    expect(() => AppConfig.fromJson([]), throwsFormatException);
    expect(() => AppConfig.fromJson(null), throwsFormatException);
  });

  group('current', () {
    late AppConfig saved;
    setUp(() => saved = AppConfig.current);
    tearDown(() => AppConfig.use(saved));

    test('throws a StateError before use() when not loaded', () {
      AppConfig.debugReset();
      expect(AppConfig.isLoaded, isFalse);
      expect(() => AppConfig.current, throwsStateError);
    });

    test('use() replaces current', () {
      final other = AppConfig.fromJson(snapshotConfigJson()..['banks'] = []);
      AppConfig.use(other);
      expect(AppConfig.isLoaded, isTrue);
      expect(AppConfig.current, same(other));
      expect(AppConfig.current.banks, isEmpty);
    });
  });
}
