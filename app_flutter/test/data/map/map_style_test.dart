// The style that ships with the app (scripts/tools/build_map_style.py).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/map_config.dart';

void main() {
  final style = jsonDecode(
    File(MapConfig.defaultStyleUrl).readAsStringSync(),
  ) as Map<String, dynamic>;
  final layers = (style['layers'] as List).cast<Map<String, dynamic>>();

  test('it is bundled and reads only from OpenFreeMap', () {
    expect(File('pubspec.yaml').readAsStringSync(), contains('- assets/map/'));
    final addresses = RegExp('https?://[^"]+')
        .allMatches(jsonEncode(style))
        .map((m) => Uri.parse(m[0]!.replaceAll(RegExp('[{}]'), '')).origin);
    expect(addresses.toSet(), {'https://tiles.openfreemap.org'});
  });

  test('it asks only for fonts an offline region of Liberty holds', () {
    final fonts = {
      for (final l in layers)
        ...?((l['layout'] as Map?)?['text-font'] as List?)?.cast<String>(),
    };
    expect(
      fonts.difference({
        'Noto Sans Regular',
        'Noto Sans Italic',
        'Noto Sans Bold',
      }),
      isEmpty,
    );
  });

  test('streets and places carry their Vietnamese names', () {
    for (final id in ['highway-name-major', 'highway-name-minor', 'poi_r1']) {
      final l = layers.singleWhere((l) => l['id'] == id);
      expect((l['layout'] as Map)['text-field'], [
        'coalesce',
        ['get', 'name:vi'],
        ['get', 'name'],
        ['get', 'name:latin'],
      ], reason: id);
    }
    expect(jsonEncode(style), isNot(contains('name_en')));
  });
}
