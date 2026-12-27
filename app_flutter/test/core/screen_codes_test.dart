// test/core/screen_codes_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/screen_codes.dart';

/// Codes inside an app use case that exist only on the web dashboard (S23.08:
/// dashboard login).
const webOnlyCodes = {'S23.08'};

/// Whether a code of the main spec's table is compiled into the app. S28 and
/// S23.10 onwards belong to the web dashboard
/// (2026-10-08-dashboard-web-design.md §6), which has its own screen-codes.ts.
bool inApp(String c) {
  if (c.startsWith('S28.')) return false;
  if (!c.startsWith('S23.')) return true;
  return int.parse(c.substring(4)) <= 9 && !webOnlyCodes.contains(c);
}

void main() {
  test('codes are Sxx.yy, sorted, unique, numbered from .01 without gaps in each use case', () {
    final codes = ScreenCodes.all;
    expect(codes, everyElement(matches(RegExp(r'^S\d{2}\.\d{2}$'))));
    expect(codes.toSet().length, codes.length);
    expect([...codes]..sort(), codes);
    final byUseCase = <String, List<int>>{};
    for (final c in codes) {
      byUseCase
          .putIfAbsent(c.substring(0, 3), () => [])
          .add(int.parse(c.substring(4)));
    }
    // Use case numbers reserved for screens outside the app (S28: studio web
    // dashboard, #161) are skipped; every other number is used, in order.
    const reserved = {'S28'};
    final useCases = byUseCase.keys.toList();
    expect(useCases, [
      for (var i = 1; i <= useCases.length + reserved.length; i++)
        if (!reserved.contains('S${i.toString().padLeft(2, '0')}'))
          'S${i.toString().padLeft(2, '0')}',
    ]);
    for (final e in byUseCase.entries) {
      expect(e.value, [
        for (var i = 1; i <= e.value.last; i++)
          if (!webOnlyCodes.contains(
            '${e.key}.${i.toString().padLeft(2, '0')}',
          ))
            i,
      ], reason: e.key);
    }
  });

  test('the code table in the main spec lists exactly these codes', () {
    final spec = File(
      '../docs/superpowers/specs/2026-10-01-remaining-screens.md',
    ).readAsStringSync();
    // Only the code table in section 2; later sections have other S-tables.
    final start = spec.indexOf('## 2. Mã màn hình');
    final table = spec.substring(start, spec.indexOf('\n## ', start + 1));
    final inSpec = RegExp(
      r'^\| (S\d\d\.\d\d) \|',
      multiLine: true,
    ).allMatches(table).map((m) => m.group(1)!).where(inApp).toList();
    expect(inSpec, ScreenCodes.all);
  });

  test('existing screens use the codes the spec assigns them', () {
    expect(ScreenCodes.splash, 'S01.01');
    expect(ScreenCodes.sessionError, 'S01.02');
    expect(ScreenCodes.login, 'S01.03');
    expect(ScreenCodes.register, 'S01.04');
    expect(ScreenCodes.role, 'S01.05');
    expect(ScreenCodes.home, 'S02.01');
    expect(ScreenCodes.bookService, 'S04.01');
    expect(ScreenCodes.profile, 'S09.01');
    expect(ScreenCodes.settings, 'S09.02');
    expect(ScreenCodes.editProfile, 'S09.03');
    expect(ScreenCodes.webLogin, 'S09.04');
  });

  test('the UI mock has a frame for S09.04 (web login sheet, #436)', () {
    final mock = File('../docs/design/ui-mock.html').readAsStringSync();
    expect(mock, contains('id="S09.04"'));
    expect(mock, contains('data-code="S09.04"'));
  });

  test('the UI mock has the 13 in-app staff frames (S23, #444)', () {
    expect(ScreenCodes.staffHome, 'S23.09');
    final mock = File('../docs/design/ui-mock.html').readAsStringSync();
    final frames = RegExp(
      r'id="(S23\.\d\d-[a-z]+)"><div class="phone" data-code="(S23\.\d\d)"',
    ).allMatches(mock).toList();
    expect(frames.map((m) => m.group(1)), [
      'S23.09-app',
      'S23.09-locked',
      'S23.06-app',
      'S23.06-chat',
      'S23.05-app',
      'S23.05-detail',
      'S23.05-act',
      'S23.01-app',
      'S23.07-app',
      'S23.02-app',
      'S23.02-hold',
      'S23.03-app',
      'S23.04-app',
    ]);
    for (final m in frames) {
      expect(m.group(1), startsWith('${m.group(2)}-'));
      expect(ScreenCodes.all, contains(m.group(2)));
    }
    final section = mock.substring(
      mock.indexOf('<h2 id="S23">'),
      mock.indexOf('<h2 id="S24">'),
    );
    expect(section, isNot(contains('chưa duyệt')));
  });
}
