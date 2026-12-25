// test/battery/photographer_profile_battery_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/photographer/photographer_intro.dart';
import 'package:photobooking/data/photographer/public_profile.dart';
import 'package:photobooking/data/user/user_profile.dart';

import '../support/blur.dart';
import '../support/content_fixtures.dart';
import '../support/idle.dart';
import '../support/profile_world.dart';

void main() {
  testWidgets('S03.01 is idle on every tab and stays in the blur budget', (
    tester,
  ) async {
    usePhoneFor(tester);
    final w = ProfileWorld();
    await w.init();
    w.profiles.add(
      PhotographerProfile(
        summary: fixturePhotographer(
          'p1',
          name: 'Minh Trí',
          verified: true,
          coverUrl: 'https://img.test/cover.jpg',
        ),
        intro: const PhotographerIntro(onboardingComplete: true),
      ),
    );
    await tester.pumpWidget(w.app('/u/p1'));
    await tester.pumpAndSettle();
    await expectIdle(tester);
    expectBlurBudget();
    for (final tab in ['Gói', 'Lịch', 'Đánh giá', 'Portfolio']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      await expectIdle(tester);
      expectBlurBudget();
    }
  });

  testWidgets('the hero blur sits behind the scroll view, is ImageFiltered, '
      'never a BackdropFilter', (tester) async {
    usePhoneFor(tester, height: 844);
    final w = ProfileWorld();
    await w.init();
    w.profiles.add(
      PhotographerProfile(
        summary: fixturePhotographer(
          'p1',
          coverUrl: 'https://img.test/cover.jpg',
        ),
        intro: const PhotographerIntro(onboardingComplete: true),
      ),
    );
    await tester.pumpWidget(w.app('/u/p1'));
    await tester.pumpAndSettle();
    expect(find.byType(ImageBackdrop), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CustomScrollView),
        matching: find.byType(ImageFiltered),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(ImageBackdrop),
        matching: find.byType(ImageFiltered),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(ImageBackdrop),
        matching: find.byType(BackdropFilter),
      ),
      findsNothing,
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('image-backdrop-layer')), findsOneWidget);
  });

  testWidgets('the owner edit sheet keeps the budget and goes idle', (
    tester,
  ) async {
    usePhoneFor(tester);
    final w = ProfileWorld(role: UserRole.photographer);
    await w.init();
    w.profiles.add(
      PhotographerProfile(
        summary: fixturePhotographer(w.uid),
        intro: const PhotographerIntro(),
      ),
    );
    await tester.pumpWidget(w.app('/u/${w.uid}'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profile-edit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('edit-intro')), findsOneWidget);
    expectBlurBudget();
    await expectIdle(tester);
  });

  testWidgets('the portfolio builds only what is on screen', (tester) async {
    usePhoneFor(tester, height: 700);
    final w = ProfileWorld();
    await w.init();
    for (var i = 0; i < 20; i++) {
      w.discovery.posts.add(
        fixturePost(
          'm$i',
          photographerId: 'p9',
          age: Duration(minutes: i + 1),
        ),
      );
    }
    w.profiles.add(
      PhotographerProfile(
        summary: fixturePhotographer('p9'),
        intro: const PhotographerIntro(onboardingComplete: true),
      ),
    );
    await tester.pumpWidget(w.app('/u/p9'));
    await tester.pumpAndSettle();
    final built = find.byWidgetPredicate((widget) {
      final k = widget.key;
      return k is ValueKey<String> && k.value.startsWith('portfolio-m');
    });
    expect(built.evaluate(), isNotEmpty, reason: 'the grid shows its tiles');
    expect(
      built.evaluate().length,
      lessThan(12),
      reason: '20 posts loaded, only the visible rows built',
    );
  });

  testWidgets('the availability month is loaded only while the calendar tab '
      'is shown', (tester) async {
    usePhoneFor(tester);
    final w = ProfileWorld();
    await w.init();
    await tester.pumpWidget(w.app('/u/p1?tab=calendar'));
    await tester.pumpAndSettle();
    expect(w.availability.watchers, 1);
    // Next month: one month at a time, the old one is released.
    await tester.tap(find.byTooltip('Tháng sau'));
    await tester.pumpAndSettle();
    expect(w.availability.watchers, 1, reason: 'one month at a time');
    await tester.tap(find.text('Đánh giá'));
    await tester.pumpAndSettle();
    expect(w.availability.watchers, 0, reason: 'left the calendar tab');
    await tester.tap(find.text('Lịch'));
    await tester.pumpAndSettle();
    expect(w.availability.watchers, 1);
    w.router.go('/home');
    await tester.pumpAndSettle();
    expect(w.availability.watchers, 0, reason: 'left the screen');
  });

  test('no timers, periodic streams or animation controllers in S03.01', () {
    final files = [
      ...Directory('lib/features/photographer_profile')
          .listSync(recursive: true),
      File('lib/core/widgets/image_backdrop.dart'),
      File('lib/core/widgets/app_avatar.dart'),
    ].whereType<File>().where((f) => f.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    for (final f in files) {
      // Doc comments may name the banned widgets ("not a BackdropFilter").
      final src = f
          .readAsLinesSync()
          .where((l) => !l.trimLeft().startsWith('//'))
          .join('\n');
      for (final banned in [
        'Timer(',
        'Timer.periodic',
        'Stream.periodic',
        'AnimationController',
        'BackdropFilter',
      ]) {
        expect(src, isNot(contains(banned)), reason: '${f.path} uses $banned');
      }
    }
  });
}
