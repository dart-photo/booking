import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/app/router.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/contact/external_launcher.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/features/viewpoints/elevation_profile_chart.dart';
import 'package:photobooking/features/viewpoints/viewpoint_route_screen.dart';

import '../../support/screen_host.dart';
import '../../support/viewpoints_world.dart';

Future<(ViewpointsWorld, FakeExternalLauncher)> _pump(
  WidgetTester tester, {
  String vp = ViewpointsWorld.caoVangId,
}) async {
  final w = ViewpointsWorld();
  final launcher = FakeExternalLauncher();
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => ViewpointRouteScreen(spotId: 's1', viewpointId: vp),
      ),
      GoRoute(
        path: '/spots/s1/map',
        builder: (_, state) {
          final q = state.uri.queryParameters;
          return Text('page-map nav=${q['nav']} vp=${q['vp']}');
        },
      ),
    ],
  );
  await tester.pumpWidget(
    screenRouterApp(
      router: router,
      overrides: <Override>[
        ...w.overrides,
        externalLauncherProvider.overrideWithValue(launcher),
      ],
    ),
  );
  // The loader animates forever until the stream answers: bounded pumps.
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  return (w, launcher);
}

void main() {
  testWidgets('mock parity S29.08-route', (tester) async {
    final (w, _) = await _pump(tester);
    for (final t in [
      'Đường đi tới chỗ đứng',
      'Ga cáp treo → Cầu Vàng',
      'Quãng đường',
      '517 m',
      'Lên dốc',
      '95 m',
      'Đi bộ',
      '≈ 17 phút',
      '1.330 m',
      'cao nhất 1.419 m',
      '1.411 m',
      '© OpenStreetMap · OpenFreeMap',
      'Chỉ đường',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(find.byType(ElevationProfileChart), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Mặt cắt độ cao: từ 1.330 m lên cao nhất 1.419 m, tới 1.411 m',
      ),
      findsOneWidget,
    );
    final scene = w.map.lastScene;
    expect(scene.lines, hasLength(1));
    expect(scene.lines.single.dashed, isTrue);
    expect(scene.pins, hasLength(2));
    expect(scene.pins.first.style, PinStyle.gps);
    expect(scene.pins.first.label, 'Ga cáp treo · 1.330 m');
    expect(scene.pins.last.label, '1.411 m');
  });

  testWidgets('Chỉ đường, in the app: the map guides to the viewpoint', (
    tester,
  ) async {
    await _pump(tester);
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('directions-in-app')));
    await tester.pumpAndSettle();
    expect(find.text('page-map nav=1 vp=vp_cauvang'), findsOneWidget);
  });

  testWidgets('Chỉ đường, Google Maps opens the viewpoint there', (
    tester,
  ) async {
    final (_, launcher) = await _pump(tester);
    await tester.tap(find.text('Chỉ đường'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('directions-maps')));
    await tester.pumpAndSettle();
    expect(
      launcher.opened.single.toString(),
      'https://www.google.com/maps/dir/?api=1&destination=15.9983,107.9881',
    );
  });

  testWidgets('a viewpoint without a path shows the empty line', (
    tester,
  ) async {
    await _pump(tester, vp: 'vp_debay');
    expect(find.text('Chưa có đường đi tới chỗ đứng này'), findsOneWidget);
    expect(find.text('Chỉ đường'), findsNothing);
  });

  test('a bare link falls back to the map, a disabled slice to the spot', () {
    expect(
      viewpointRouteRedirect(enabled: true, spotId: 's1'),
      '/spots/s1/map',
    );
    expect(
      viewpointRouteRedirect(enabled: true, spotId: 's1', vp: ''),
      '/spots/s1/map',
    );
    expect(
      viewpointRouteRedirect(enabled: true, spotId: 's1', vp: 'v'),
      isNull,
    );
    expect(
      viewpointRouteRedirect(enabled: false, spotId: 's1', vp: 'v'),
      '/spots/s1',
    );
  });
}
