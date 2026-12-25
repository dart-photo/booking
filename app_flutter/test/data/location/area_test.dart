import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/location/area.dart';

void main() {
  test('config areas: unique ids, more than 8 entries, valid centres', () {
    expect(
      configAreas.length,
      greaterThan(8),
      reason: 'S02.05 shows search above 8',
    );
    expect(
      configAreas.map((a) => a.id).toSet(),
      hasLength(configAreas.length),
    );
    for (final a in configAreas) {
      expect(a.name.trim(), isNotEmpty);
      expect(a.geohash5, hasLength(5));
      expect(a.lat, inInclusiveRange(8, 24), reason: a.name);
      expect(a.lng, inInclusiveRange(102, 110), reason: a.name);
    }
    expect(configAreas.map((a) => a.name), contains('Quận 1, TP.HCM'));
  });

  test('the built-in repository returns the config areas', () async {
    expect(await const BuiltInAreaRepository().list(), configAreas);
  });

  test('a saved area keeps name, id and geohash5 only', () {
    final saved = configAreas.first.toSaved();
    final json = saved.toJson();
    expect(json.keys.toSet(), {'id', 'name', 'geohash5'});
    expect(SavedArea.fromJson(json), saved);
  });

  test('the centre of a saved area is inside its own cell', () {
    final a = configAreas.first;
    final c = a.toSaved().center;
    expect((c.lat - a.lat).abs(), lessThan(0.05));
    expect((c.lng - a.lng).abs(), lessThan(0.05));
  });

  test('fromJson rejects broken data', () {
    expect(() => SavedArea.fromJson({'id': 'x'}), throwsFormatException);
    expect(
      () => SavedArea.fromJson({'id': 'x', 'name': 'X', 'geohash5': 'abc'}),
      throwsFormatException,
    );
    expect(
      () => SavedArea.fromJson({'id': 'x', 'name': 'X', 'geohash5': 'zzzza'}),
      throwsFormatException,
      reason: '"a" is not a geohash character',
    );
  });
}
