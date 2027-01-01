import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/data/map/city_buildings.dart';
import 'package:photobooking/data/map/map_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _index =
    '{"version":1,"minzoom":14,"maxzoom":15,"cities":[{"id":"hn",'
    '"bounds":[105.7,20.93,105.95,21.12],"tiles":"r1/hn/{z}/{x}/{y}.pbf"}]}';

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  CityBuildingsSource source(
    Future<http.Response> Function(http.Request) answer, {
    String base = 'https://x/map3d',
  }) =>
      CityBuildingsSource(base: base, prefs: prefs, client: MockClient(answer));
  Future<http.Response> ok(http.Request _) async => http.Response(_index, 200);
  Future<http.Response> down(http.Request _) async =>
      throw http.ClientException('no network');

  test('the index gives each city its box and full tile address', () {
    final b = CityBuildings.parse(_index, base: 'https://x/map3d');
    expect(b.minZoom, 14);
    expect(b.maxZoom, 15);
    expect(b.cities.single.tiles, 'https://x/map3d/r1/hn/{z}/{x}/{y}.pbf');
    expect(b.cities.single.bounds, [105.7, 20.93, 105.95, 21.12]);
  });

  test('an index of a later format or a broken one is refused', () {
    for (final text in [
      _index.replaceFirst('"version":1', '"version":2'),
      '{"version":1}',
      '{"version":1,"minzoom":14,"maxzoom":15,"cities":[]}',
      'no json',
    ]) {
      expect(
        () => CityBuildings.parse(text, base: 'https://x'),
        throwsFormatException,
        reason: text,
      );
    }
  });

  test('it is asked once while the app runs', () async {
    var asked = 0;
    final s = source((r) {
      asked++;
      expect(r.url, Uri.parse('https://x/map3d/index.json'));
      return ok(r);
    });
    await Future.wait([s.load(), s.load()]);
    await s.load();
    expect(asked, 1);
  });

  test(
    'without the file the base map stays, and the next map asks again',
    () async {
      var code = 404;
      final s = source((_) async => http.Response(_index, code));
      expect(await s.load(), isNull);
      code = 200;
      expect(await s.load(), isNotNull);
    },
  );

  test(
    'without a network the last index is used, but not another address\'s',
    () async {
      expect(await source(down).load(), isNull);
      await source(ok).load();
      expect((await source(down).load())!.cities.single.id, 'hn');
      expect(await source(down, base: 'https://y').load(), isNull);
    },
  );

  test('the filter keeps what the base layer already hides', () {
    final style = jsonDecode(
      File(MapConfig.defaultStyleUrl).readAsStringSync(),
    ) as Map<String, dynamic>;
    final layer = (style['layers'] as List)
        .cast<Map<String, dynamic>>()
        .singleWhere((l) => l['id'] == 'building-3d');
    final filter = CityBuildings.parse(_index, base: '').outsideFilter;
    expect(filter[1], layer['filter']);
    expect(jsonEncode(filter), contains('[105.7,20.93]'));
    // Low, middle and high buildings look the same on both sides of the edge.
    expect(
      (kBuildingColor.last as List).skip(3),
      ((layer['paint'] as Map)['fill-extrusion-color'] as List).skip(3),
    );
  });
}
