// test/battery/skills_battery_test.dart
//
// Battery guards for S08.02/S08.03 (skills screen) and S08.04 (evidence sheet).
// Adapted from the Firestore-era plan: `.snapshots(` is gone (the API
// repository is one-shot reads), so the source audit bans streams, timers and
// animation controllers instead. The sheet is now reached by choosing the
// "Chuyên sâu" level (the `evidence-edit-*` button only exists then); the
// grid-is-lazy / decode-size checks live in the evidence picker tests.
// ignore_for_file: deprecated_member_use
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/features/skills/own_posts_controller.dart';
import 'package:photobooking/features/skills/skills_controller.dart';

import '../support/blur.dart';
import '../support/content_fixtures.dart';
import '../support/idle.dart';
import '../support/skills_app.dart';
import '../support/skills_world.dart';

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

Future<SkillsWorld> _world() => SkillsWorld.create(
  posts: (uid) => [
    for (var i = 0; i < 40; i++)
      fixturePost(
        'm$i',
        photographerId: uid,
        age: Duration(minutes: i + 1),
      ),
  ],
);

Future<void> _tap(WidgetTester tester, Finder f) async {
  await tester.ensureVisible(f);
  await tester.pumpAndSettle();
  await tester.tap(f);
  await tester.pumpAndSettle();
}

Finder _key(String k) => find.byKey(Key(k));

Finder _level(String id, String label) =>
    find.descendant(of: _key('level-$id'), matching: find.text(label));

void main() {
  testWidgets(
    'S08.02/S08.03: idle at rest and after edits; one blur; one read',
    (tester) async {
      _phone(tester);
      final w = await _world();
      await tester.pumpWidget(skillsApp(w, initialLocation: '/setup/3'));
      await expectIdle(tester);
      expectBlurBudget(max: 1);
      await _tap(tester, _key('specialty-portrait'));
      await expectIdle(tester);
      await _tap(tester, _level('portrait', 'Cơ bản'));
      FocusManager.instance.primaryFocus?.unfocus();
      await expectIdle(tester);
      expect(
        find.descendant(
          of: find.byType(SkillChip),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
      expect(
        find.descendant(
          of: find.byType(LevelSelector),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
      expect(w.skills.loadCalls, 1, reason: 'one read per visit, no polling');
    },
  );

  testWidgets(
    'S08.04 open: idle, sheet frame is the only extra blur, no blur in tiles',
    (tester) async {
      _phone(tester);
      final w = await _world();
      await tester.pumpWidget(skillsApp(w, initialLocation: '/setup/3'));
      await tester.pumpAndSettle();
      await _tap(tester, _key('specialty-portrait'));
      await _tap(tester, _level('portrait', 'Chuyên sâu'));
      await _tap(tester, _key('evidence-edit-portrait'));
      expect(find.byType(EvidencePicker), findsOneWidget);
      await expectIdle(tester);
      expectBlurBudget(max: 2);
      expect(
        find.descendant(
          of: find.byType(EvidencePicker),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
      await tester.tap(_key('evidence-m0'));
      await expectIdle(tester);
      expect(w.skills.loadCalls, 1, reason: 'the sheet never rereads skills');
    },
  );

  testWidgets('closing S08.04 and S08.02 disposes their providers', (
    tester,
  ) async {
    _phone(tester);
    final w = await _world();
    await tester.pumpWidget(skillsApp(w, initialLocation: '/start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('open skills'));
    await tester.pumpAndSettle();
    await _tap(tester, _key('specialty-portrait'));
    await _tap(tester, _level('portrait', 'Chuyên sâu'));
    await _tap(tester, _key('evidence-edit-portrait'));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
      listen: false,
    );
    expect(container.exists(ownPostsProvider), isTrue);
    await _tap(tester, _key('evidence-m0')); // Xong needs one pick
    await _tap(tester, _key('evidence-done'));
    expect(find.byType(EvidencePicker), findsNothing);
    expect(container.exists(ownPostsProvider), isFalse, reason: 'sheet closed');
    expect(container.exists(skillsControllerProvider), isTrue);
    // Untick the genre (it now has evidence, so confirm) so the draft equals what the screen opened with; Back
    // then leaves without the confirmation sheet.
    await _tap(tester, _key('specialty-portrait'));
    await _tap(tester, find.text('Bỏ thể loại'));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('open skills'), findsOneWidget);
    expect(
      container.exists(skillsControllerProvider),
      isFalse,
      reason: 'screen closed',
    );
  });

  test('the skills code opens no stream, listener or timer', () {
    for (final dir in ['lib/data/skills', 'lib/features/skills']) {
      for (final f in Directory(
        dir,
      ).listSync(recursive: true).whereType<File>()) {
        final src = f.readAsStringSync();
        for (final banned in [
          'Timer.periodic',
          'Timer(',
          'Stream.periodic',
          'StreamController',
          'StreamProvider',
          'AnimationController(',
          'Ticker(',
          '.listen(',
          '.snapshots(',
        ]) {
          expect(src, isNot(contains(banned)), reason: '${f.path}: $banned');
        }
      }
    }
    for (final f in [
      'lib/data/skills/skills_repository.dart',
      'lib/data/skills/http_skills_repository.dart',
    ]) {
      expect(File(f).readAsStringSync(), isNot(contains('Stream<')), reason: f);
    }
  });
}
