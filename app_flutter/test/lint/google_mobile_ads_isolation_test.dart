import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// The needle is assembled from parts so this file does not match itself.
const _needle = ['package:google', '_mobile_ads/'];
const _allowed = {'lib/data/ads/google_mobile_ad_network.dart'};

void main() {
  test('only the AdMob adapter imports google_mobile_ads (#431)', () {
    final needle = _needle.join();
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (_allowed.contains(f.path)) continue;
      if (f.readAsStringSync().contains(needle)) offenders.add(f.path);
    }
    expect(
      offenders,
      isEmpty,
      reason:
          'AdMob stays behind AdNetwork (lib/data/ads/ad_network.dart): '
          '${offenders.join(', ')}',
    );
    for (final allowed in _allowed) {
      expect(File(allowed).readAsStringSync(), contains(needle));
    }
  });
}
