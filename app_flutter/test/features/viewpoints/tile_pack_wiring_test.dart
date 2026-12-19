import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/features/viewpoints/internal/capture_controller.dart';
import 'package:photobooking/features/viewpoints/internal/capture_screen.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_screen.dart';

import '../../support/capture_world.dart';
import '../../support/fake_spot_repository.dart';
import '../../support/screen_host.dart';
import '../../support/viewpoints_world.dart';

Spot _spot(String id) => Spot(
  id: id,
  name: 'Bà Nà Hills',
  city: 'Đà Nẵng',
  areaCode: 'dn',
  lat: 15.9979,
  lng: 107.9877,
  radiusM: 1000,
  cover: null,
  pinned: false,
  hidden: false,
  archived: false,
  description: 'Mô tả.',
  tips: const [],
  seasonMonths: const [],
  stats: const SpotStats(
    posts14d: 0,
    events: 0,
    bookings14d: 0,
    openSchedules: 0,
    providersWeek: 0,
    providersWeekend: 0,
  ),
);

Future<void> _frames(WidgetTester tester, [int n = 12]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<ViewpointsWorld> _map(WidgetTester tester, ViewpointsWorld w) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final spots = FakeSpotRepository()..seedSpot(_spot('s1'));
  await tester.pumpWidget(
    screenRouterApp(
      router: GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const ViewpointMapScreen(spotId: 's1'),
          ),
        ],
      ),
      overrides: [
        ...w.overrides,
        spotRepositoryProvider.overrideWithValue(spots),
      ],
    ),
  );
  await _frames(tester);
  return w;
}

void main() {
  testWidgets('internal map ensures one pack for the spot', (tester) async {
    final w = ViewpointsWorld()
      ..asCreator()
      ..seedStaffRows();
    await _map(tester, w);
    expect(w.tilePacks.ensured, ['s1']);
    // 1000 m radius + 300 m margin on every side.
    final b = w.tilePacks.bounds.single;
    expect(b.north - b.south, closeTo(2 * 1300 / 111194.9, 1e-4));
    await _frames(tester);
    expect(w.tilePacks.ensured, ['s1']);
  });

  testWidgets('customer map ensures none', (tester) async {
    final w = ViewpointsWorld();
    await _map(tester, w);
    expect(w.tilePacks.ensured, isEmpty);
  });

  testWidgets('capture ensures the pack of the chosen spot', (tester) async {
    final w = CaptureWorld();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.reset();
      w.dispose();
    });
    await tester.pumpWidget(
      screenRouterApp(
        router: GoRouter(
          initialLocation: '/capture',
          routes: [
            GoRoute(
              path: '/capture',
              builder: (_, _) =>
                  const CaptureScreen(args: CaptureArgs(spotId: 's1')),
            ),
          ],
        ),
        overrides: w.overrides,
      ),
    );
    await _frames(tester);
    expect(w.w.tilePacks.ensured, ['s1']);
  });
}
