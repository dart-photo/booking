// test/battery/photographer_setup_battery_test.dart
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/data/photographer/service_package.dart';
import 'package:photobooking/features/calendar/my_calendar_screen.dart';
import 'package:photobooking/features/photographer_setup/setup_intro_screen.dart';
import 'package:photobooking/features/photographer_setup/setup_packages_screen.dart';

import '../support/blur.dart';
import '../support/calendar_finders.dart';
import '../support/idle.dart';
import '../support/photographer_world.dart';

final _routes = <RouteBase>[
  GoRoute(path: '/setup/1', builder: (_, _) => const SetupIntroScreen()),
  GoRoute(path: '/setup/2', builder: (_, _) => const SetupPackagesScreen()),
  GoRoute(path: '/work/calendar', builder: (_, _) => const MyCalendarScreen()),
];

Future<PhotographerWorld> _world() async {
  final w = PhotographerWorld();
  await w.init();
  w.packages.seed(
    w.uid,
    const ServicePackage(
      id: 'a',
      name: 'Chân dung 2 giờ',
      priceVnd: 1500000,
      durationMinutes: 120,
    ),
  );
  w.availability.seed(
    w.uid,
    AvailabilityDay(
      day: DateTime.utc(2026, 10, 10),
      state: DayState.booked,
      bookingId: 'b1',
    ),
  );
  return w;
}

Future<void> _settleSnackBars(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('S08.01 step 1 is idle at rest and after typing', (tester) async {
    final w = await _world();
    await tester.pumpWidget(w.app(location: '/setup/1', routes: _routes));
    await tester.pumpAndSettle();
    await expectIdle(tester);
    expectBlurBudget();
    await tester.enterText(
      find.byKey(const Key('setup-bio')),
      'Ánh sáng tự nhiên.',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await expectIdle(tester);
    expectBlurBudget();
  });

  testWidgets('S08.01 step 2 listens to the packages only while open', (
    tester,
  ) async {
    final w = await _world();
    await tester.pumpWidget(w.app(location: '/setup/2', routes: _routes));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('package-a')), findsOneWidget);
    expect(w.packages.watchers, 1);
    await expectIdle(tester);
    expectBlurBudget();
    w.router.go('/home');
    await tester.pumpAndSettle();
    expect(w.packages.watchers, 0);
  });

  testWidgets('S06.04: one month listener at a time, idle, closed on leave', (
    tester,
  ) async {
    final h = tester.ensureSemantics();
    final w = await _world();
    await tester.pumpWidget(w.app(location: '/work/calendar', routes: _routes));
    await tester.pumpAndSettle();
    expect(w.availability.watchers, 1);
    await expectIdle(tester);
    expectBlurBudget();
    for (final m in ['Tháng 11', 'Tháng 12', 'Tháng 11']) {
      await tester.tap(find.text(m));
      await tester.pumpAndSettle();
      expect(
        w.availability.watchers,
        1,
        reason: 'switching to $m keeps exactly one month open',
      );
    }
    await tester.tap(find.text('Tháng 10'));
    await tester.pumpAndSettle();
    expect(w.availability.watchers, 1);
    await tester.tap(dayByLabel('13 tháng 10, rảnh'));
    await _settleSnackBars(tester);
    await expectIdle(tester);
    expectBlurBudget();
    w.router.go('/home');
    await tester.pumpAndSettle();
    expect(w.availability.watchers, 0);
    h.dispose();
  });

  group('source audit', () {
    test('no timers, periodic streams or animation controllers', () {
      final files = [
        ...Directory('lib/features/photographer_setup')
            .listSync(recursive: true),
        ...Directory('lib/features/calendar').listSync(recursive: true),
        File('lib/core/widgets/app_calendar.dart'),
        File('lib/core/widgets/availability_calendar.dart'),
        File('lib/core/calendar_days.dart'),
        File('lib/core/vnd_input.dart'),
      ].whereType<File>().where((f) => f.path.endsWith('.dart')).toList();
      expect(files, isNotEmpty);
      for (final f in files) {
        final src = f.readAsStringSync();
        for (final banned in [
          'Timer(',
          'Timer.periodic',
          'Stream.periodic',
          'AnimationController',
        ]) {
          expect(
            src,
            isNot(contains(banned)),
            reason: '${f.path} uses $banned',
          );
        }
      }
    });

    test(
      'these screens and their data use no Firebase or Firestore package',
      () {
        final files = [
          ...Directory('lib/features/photographer_setup')
              .listSync(recursive: true),
          ...Directory('lib/features/calendar').listSync(recursive: true),
          ...Directory('lib/data/photographer').listSync(recursive: true),
        ].whereType<File>().where((f) => f.path.endsWith('.dart'));
        final offenders = files
            .where(
              (f) =>
                  RegExp(r'''package:(cloud_firestore|firebase_\w+)/''')
                      .hasMatch(f.readAsStringSync()),
            )
            .map((f) => f.path);
        expect(offenders, isEmpty);
      },
    );
  });
}
