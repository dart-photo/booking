import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// #431 placement guardrails: ads show in exactly two places, the waiting
// slot (S05.02 while the customer waits, S13.03) and the unlock-more gate
// (S02.06, S02.07). Never on payment (S04.04), chat (S07.*), disputes and
// help (S18.*) or the photographer's work screens (S06.*, S14.*).
//
// The needles are assembled from parts so this file never matches itself.
final _adsImport = ['package:photobooking/features/', 'ads/'].join();

final _adWidgets = [
  ['Waiting', 'AdSlot'].join(),
  ['Unlock', 'MoreTile'].join(),
  ['show', 'UnlockAd'].join(),
];

/// The ad widgets live here and may import each other.
const _adsHome = 'lib/features/ads/';

/// The only screens allowed to show an ad.
const _allowedScreens = {
  'lib/features/booking/booking_detail_screen.dart', // S05.02
  'lib/features/instant/waiting_view.dart', // S13.03
  'lib/features/find/find_screen.dart', // S02.06
  'lib/features/explore/search/explore_search_screen.dart', // S02.07
};

/// Never an ad here, whatever else changes.
const _banned = [
  'lib/features/payment/', // S04.04
  'lib/features/chat/', // S07.*
  'lib/features/disputes/', // S18.*
  'lib/features/help/', // S18.*
  'lib/features/work/', // S06.*
  'lib/features/instant_work/', // S14.*
];

Iterable<File> _dartFiles(String root) sync* {
  final dir = Directory(root);
  if (!dir.existsSync()) return;
  for (final f in dir.listSync(recursive: true)) {
    if (f is File && f.path.endsWith('.dart')) yield f;
  }
}

String _rel(File f) => f.path.replaceAll(r'\', '/');

void main() {
  test('only the four allowed screens import or use the ad widgets (#431)', () {
    final offenders = <String>[];
    for (final f in _dartFiles('lib')) {
      final path = _rel(f);
      if (path.startsWith(_adsHome) || _allowedScreens.contains(path)) {
        continue;
      }
      final src = f.readAsStringSync();
      if (src.contains(_adsImport) || _adWidgets.any(src.contains)) {
        offenders.add(path);
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          '#431 guardrail: ads appear only on S05.02 (customer waiting), '
          'S13.03, S02.06 and S02.07 (${_allowedScreens.join(', ')}); '
          'found in ${offenders.join(', ')}',
    );
    // Each allowed screen really shows its ad, so the list stays honest.
    for (final path in _allowedScreens) {
      expect(
        File(path).readAsStringSync(),
        contains(_adsImport),
        reason: '$path is on the allow list but shows no ad',
      );
    }
  });

  test('payment, chat, disputes, help and work screens never mention an ad '
      'widget (#431)', () {
    final offenders = <String>[];
    for (final root in _banned) {
      for (final f in _dartFiles(root)) {
        final src = f.readAsStringSync();
        if (src.contains(_adsImport) || _adWidgets.any(src.contains)) {
          offenders.add(_rel(f));
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason:
          '#431 guardrail: no ad on payment (S04.04), chat (S07.*), '
          'disputes and help (S18.*) or the photographer work screens '
          '(S06.*, S14.*): ${offenders.join(', ')}',
    );
  });
}
