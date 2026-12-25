import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The needle is assembled from parts so this file does not match itself.
const _needle = ['package:maplibre', '_gl/'];
const _allowed = {'lib/data/map/maplibre_map_engine.dart'};

void main() {
  test('only the MapLibre adapter imports maplibre_gl', () {
    final needle = _needle.join();
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (_allowed.contains(f.path)) continue;
      if (f.readAsStringSync().contains(needle)) offenders.add(f.path);
    }
    expect(offenders, isEmpty, reason: offenders.join(', '));
  });
}
