// S29.07 (be#223): the position stream drains the battery, so few screens may
// open it, guiding draws at most a frame a second, and stopping ends it all.
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/sensors/compass.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_screen.dart';

import '../support/fake_spot_repository.dart';
import '../support/idle.dart';
import '../support/nav_world.dart';
import '../support/screen_host.dart';
import '../support/viewpoints_world.dart';

void main() {
  test('only three places open the position stream', () {
    final users = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            !f.path.startsWith('lib/data/location/') &&
            f.readAsStringSync().contains('.watchFixes('))
          f.path,
    ]..sort();
    expect(users, [
      'lib/features/instant/meet_controller.dart',
      'lib/features/viewpoints/internal/capture_screen.dart',
      'lib/features/viewpoints/nav/live_map_controller.dart',
    ]);
  });

  testWidgets('guided and standing still: a frame a second at most; stopped, '
      'backgrounded or closed: nothing', (tester) async {
    final w = ViewpointsWorld()
      ..location.status = LocationPermissionStatus.granted;
    w.repo.spots['s1'] = ViewpointsWorld.bare();
    final compass = FakeCompass();
    bool reading() => w.location.watched || compass.listened;
    final router = GoRouter(
      initialLocation: '/map',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox.shrink(),
          routes: [
            GoRoute(
              path: 'map',
              builder: (_, _) =>
                  const ViewpointMapScreen(spotId: 's1', navigate: true),
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          ...w.overrides,
          compassProvider.overrideWithValue(compass),
          spotRepositoryProvider.overrideWithValue(
            FakeSpotRepository()..seedSpot(navSpot()),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    w.location.emit(navFix(navPoint(north: -1500)));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(reading(), isTrue);

    // The compass trembles 16 times a second, the position jitters each one.
    var frames = 0;
    for (var tick = 0; tick < 160; tick++) {
      if (tick % 16 == 0) {
        w.location.emit(
          navFix(navPoint(north: -1500, east: (tick % 3).toDouble())),
        );
      }
      compass.emit(tick.isEven ? 358 : 3);
      await tester.pump(const Duration(microseconds: 62500));
      if (tester.binding.hasScheduledFrame) frames++;
    }
    expect(frames, lessThanOrEqualTo(11));

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(reading(), isFalse);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(reading(), isTrue);

    await tester.tap(find.text('Dừng dẫn đường'));
    await tester.pumpAndSettle();
    expect(reading(), isFalse);
    await expectIdle(tester);

    // Closing ends it at once, before the screen has slid away.
    await tester.tap(find.byKey(const Key('vp-my-location')));
    await tester.pumpAndSettle();
    expect(reading(), isTrue);
    router.pop();
    await tester.pump();
    expect(reading(), isFalse);
    await tester.pumpAndSettle();
  });
}
