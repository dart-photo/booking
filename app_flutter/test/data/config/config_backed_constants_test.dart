import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking_rules.dart';
import 'package:photobooking/data/earnings/payout_account_rules.dart';
import 'package:photobooking/data/earnings/vn_banks.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/skills/skill_taxonomy.dart';
import 'package:photobooking/data/taxonomy/builtin_taxonomy.dart';

import '../../support/test_config.dart';

Map<String, Object?> _bank(String code, String bin) => {
  'code': code,
  'bin': bin,
  'shortName': code,
  'name': 'Ngân hàng $code',
};

void main() {
  test('vnBanks follows the config', () {
    useEditedConfig(
      (j) => j['banks'] = [_bank('AAA', '111111'), _bank('BBB', '222222')],
    );
    expect(vnBanks, hasLength(2));
    expect(vnBanks.first.code, 'AAA');
    expect(identical(vnBanks, vnBanks), isTrue, reason: 'one list per config');
  });

  test('bankByCode finds a bank only from the config', () {
    expect(bankByCode('VCB')?.bin, '970436');
    useEditedConfig((j) => j['banks'] = [_bank('AAA', '111111')]);
    expect(bankByCode('AAA')?.bin, '111111');
    expect(bankByCode('VCB'), isNull);
  });

  test('account limits follow the config', () {
    expect(normalizeAccountNumber('1234567'), '1234567');
    useEditedConfig((j) {
      final p = j['payoutAccount']! as Map<String, Object?>;
      p['accountNumberMin'] = 8;
      p['accountNumberMax'] = 12;
    });
    expect(accountNumberMin, 8);
    expect(accountNumberMax, 12);
    expect(normalizeAccountNumber('1234567'), isNull);
    expect(normalizeAccountNumber('12345678'), '12345678');
    expect(normalizeAccountNumber('123456789012'), '123456789012');
    expect(normalizeAccountNumber('1234567890123'), isNull);
  });

  test('holder name limits follow the config', () {
    useEditedConfig(
      (j) => (j['payoutAccount']! as Map<String, Object?>)['holderNameMax'] = 5,
    );
    expect(normalizeHolderName('Nam'), 'NAM');
    expect(normalizeHolderName('Nguyen Van A'), isNull);
  });

  test('kSpecialties follows the config and labels resolve from it', () {
    useEditedConfig((j) {
      (j['taxonomy']! as Map<String, Object?>)['specialties'] = [
        {'id': 'astro', 'labelVi': 'Thiên văn'},
      ];
    });
    expect(kSpecialties.map((o) => o.id), ['astro']);
    expect(specialtyLabel('astro'), 'Thiên văn');
    expect(specialtyLabel('portrait'), 'portrait');
    expect(
      builtInSkillCatalog.label(SkillGroup.specialty, 'astro'),
      'Thiên văn',
    );
    expect(
      builtInSkillCatalog.isKnown(SkillGroup.specialty, 'portrait'),
      isFalse,
    );
  });

  test(
    'builtInAreas follows the config and BuiltInAreaRepository returns them',
    () async {
      useEditedConfig(
        (j) => j['areas'] = [
          {
            'code': 'vt',
            'parentCode': null,
            'level': 'area',
            'name': 'Vũng Tàu',
            'lat': 10.346,
            'lng': 107.0843,
          },
        ],
      );
      const vt = AreaOption(
        id: 'vt',
        name: 'Vũng Tàu',
        lat: 10.346,
        lng: 107.0843,
      );
      expect(builtInAreas, [vt]);
      expect(await const BuiltInAreaRepository().list(), [vt]);
    },
  );

  test(
    'an empty areas list gives an empty picker list without throwing',
    () async {
      useEditedConfig((j) => j['areas'] = []);
      expect(builtInAreas, isEmpty);
      expect(await const BuiltInAreaRepository().list(), isEmpty);
    },
  );

  test('ImagePurpose.avatar.maxBytes follows the config', () {
    expect(ImagePurpose.avatar.maxBytes, 512 * 1024);
    useEditedConfig((j) {
      final purposes =
          (j['upload']! as Map<String, Object?>)['purposes']! as List;
      (purposes.firstWhere((p) => (p as Map)['code'] == 'avatar')
              as Map)['maxBytes'] =
          1000;
    });
    expect(ImagePurpose.avatar.maxBytes, 1000);
  });

  test('a purpose missing from the config throws a StateError naming it', () {
    useEditedConfig((j) {
      final purposes =
          (j['upload']! as Map<String, Object?>)['purposes']! as List;
      purposes.removeWhere((p) => (p as Map)['code'] == 'chat');
    });
    expect(
      () => ImagePurpose.chat.maxBytes,
      throwsA(
        isA<StateError>().having((e) => e.message, 'message', contains('chat')),
      ),
    );
    expect(ImagePurpose.avatar.longSide, 512);
  });

  test('BookingRules.computeDeposit uses the configured upfront percent', () {
    expect(BookingRules.computeDeposit(1000000), (
      deposit: 1000000,
      remaining: 0,
    ));
    useEditedConfig(
      (j) => (j['money']! as Map<String, Object?>)['upfrontPercent'] = 30,
    );
    expect(BookingRules.upfrontPercent, 30);
    expect(BookingRules.computeDeposit(1000000), (
      deposit: 300000,
      remaining: 700000,
    ));
  });

  test('no old literals remain in lib', () {
    const literals = [
      '970436',
      "'hcm-q1'",
      "'natural_light'",
      'maxBytes: 512 * 1024',
    ];
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final text = f.readAsStringSync();
      for (final l in literals) {
        if (text.contains(l)) offenders.add('${f.path}: $l');
      }
    }
    expect(offenders, isEmpty);
  });
}
