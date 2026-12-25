// test/data/contracts/area_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/location/area_catalog_repository.dart';

/// be#66 query table: what is typed → the first suggested code (null: none).
const areaQueryTable = <String, String?>{
  'can tho': 'can-tho',
  'Cần Thơ': 'can-tho',
  'CAN THO': 'can-tho',
  'hn': 'hn',
  'ha noi': 'hn',
  'hcm': 'hcm',
  'sg': 'hcm',
  'sai gon': 'hcm',
  'tp hcm': 'hcm',
  'TP.HCM': 'hcm',
  'Hồ Chí Minh': 'hcm',
  'dn': 'dn',
  'da nang': 'dn',
  'hue': 'hue',
  'binh duong': 'hcm',
  'ba ria vung tau': 'hcm',
  'q1': 'hcm-q1',
  'da l': 'da-lat',
  'x': null,
  'zzzz': null,
};

/// The fake and the HTTP adapter agree on what the area catalogue suggests.
void areaCatalogContract(
  String name,
  Future<AreaCatalogRepository> Function() make,
) {
  group('$name area catalogue contract', () {
    for (final e in areaQueryTable.entries) {
      test('suggest "${e.key}" -> ${e.value ?? 'nothing'}', () async {
        final repo = await make();
        final got = await repo.suggest(e.key);
        if (e.value == null) {
          expect(got, isEmpty);
        } else {
          expect(got, isNotEmpty);
          expect(got.first.id, e.value);
        }
      });
    }

    test('byCode finds a known area and null for an unknown one', () async {
      final repo = await make();
      expect((await repo.byCode('can-tho'))?.name, 'Cần Thơ');
      expect(await repo.byCode('zz-nowhere'), isNull);
    });

    test('children of a province are its areas', () async {
      final repo = await make();
      final kids = await repo.children('hcm');
      expect(kids.map((a) => a.id), contains('hcm-q1'));
      expect(kids.map((a) => a.id), isNot(contains('hn')));
    });
  });
}
