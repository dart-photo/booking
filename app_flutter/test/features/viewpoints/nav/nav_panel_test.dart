import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/nav/live_map_controller.dart';
import 'package:photobooking/features/viewpoints/nav/nav_guide.dart';
import 'package:photobooking/features/viewpoints/nav/nav_panel.dart';

import '../../../support/nav_world.dart';
import '../../../support/screen_host.dart';

final _path = SpotPath(
  id: 'p',
  name: 'p',
  line: [navPoint(), navPoint(east: 170, north: 170)],
);

ViewpointNavTarget _viewpoint({bool path = true}) => ViewpointNavTarget(
  PublicViewpoint(
    id: 'v',
    name: 'Cầu Vàng · đầu cầu phía tây',
    point: navPoint(east: 170, north: 170),
  ),
  path: path ? _path : null,
);

LiveMapState _state({
  NavTarget? target,
  MapPoint? me,
  double? headingDeg,
  bool coarse = false,
  bool stale = false,
  bool arrived = false,
}) => LiveMapState(
  live: true,
  target: target ?? _viewpoint(),
  fix: me == null ? null : navFix(me),
  headingDeg: headingDeg,
  coarse: coarse,
  stale: stale,
  arrived: arrived,
);

Future<List<String>> _pump(
  WidgetTester tester,
  LiveMapState state, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Brightness brightness = Brightness.dark,
  VoidCallback? onViewpoint,
}) async {
  final taps = <String>[];
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    screenApp(
      textScale: textScale,
      brightness: brightness,
      home: Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: NavPanel(
            state: state,
            onMaps: () => taps.add('maps'),
            onStop: () => taps.add('stop'),
            onDone: () => taps.add('done'),
            onViewpoint: onViewpoint,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return taps;
}

void main() {
  testWidgets('mock parity S29.07-nav', (tester) async {
    final semantics = tester.ensureSemantics();
    final taps = await _pump(tester, _state(me: navPoint(), headingDeg: 45));
    expect(find.text('Cầu Vàng · đầu cầu phía tây'), findsOneWidget);
    expect(find.text('Hướng đông bắc · theo đường đi bộ'), findsOneWidget);
    expect(find.text('240 m'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Còn 240 mét, hướng đông bắc')),
      findsOneWidget,
    );
    expect(find.byType(CtaSurface), findsNothing);
    await tester.tap(find.text('Google Maps'));
    await tester.tap(find.text('Dừng dẫn đường'));
    expect(taps, ['maps', 'stop']);
    semantics.dispose();
  });

  testWidgets('the arrow points the way as the phone is held', (tester) async {
    double angle() {
      final m = tester
          .widget<Transform>(find.byKey(const Key('nav-arrow')))
          .transform;
      return math.atan2(m.entry(1, 0), m.entry(0, 0)) * 180 / math.pi;
    }

    await _pump(tester, _state(me: navPoint(), headingDeg: 45));
    expect(angle(), closeTo(0, 1));
    await _pump(tester, _state(me: navPoint(), headingDeg: 0));
    expect(angle(), closeTo(45, 1));
    await _pump(tester, _state(me: navPoint()));
    expect(angle(), closeTo(45, 1));
  });

  testWidgets('without a path it says it is the straight line', (tester) async {
    await _pump(
      tester,
      _state(target: _viewpoint(path: false), me: navPoint()),
    );
    expect(find.text('Hướng đông bắc · theo đường chim bay'), findsOneWidget);
  });

  testWidgets('mock parity S29.07-nav-far: Google Maps is the main button', (
    tester,
  ) async {
    final taps = await _pump(
      tester,
      _state(target: SpotNavTarget(navSpot()), me: navPoint(north: -18000)),
    );
    expect(find.text('18 km'), findsOneWidget);
    expect(
      find.text(
        'Bạn còn ở xa. Đi bằng Google Maps, tới gần thì mở lại dẫn đường '
        'trong app.',
      ),
      findsOneWidget,
    );
    expect(
      find.ancestor(
        of: find.text('Mở Google Maps'),
        matching: find.byType(CtaSurface),
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Mở Google Maps'));
    expect(taps, ['maps']);
  });

  testWidgets('mock parity S29.07-arrived', (tester) async {
    var opened = 0;
    final taps = await _pump(
      tester,
      _state(me: navPoint(east: 170, north: 165), arrived: true),
      onViewpoint: () => opened++,
    );
    expect(find.text('Bạn đã đến Cầu Vàng · đầu cầu phía tây'), findsOneWidget);
    expect(
      find.text('Bản đồ vẫn hiện vị trí để bạn đi quanh.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Xem chỗ đứng'));
    expect(opened, 1);
    await tester.tap(find.text('Xong'));
    expect(taps, ['done']);
  });

  testWidgets('arrived at the whole spot: no viewpoint to open', (
    tester,
  ) async {
    await _pump(
      tester,
      _state(target: SpotNavTarget(navSpot()), me: navPoint(), arrived: true),
    );
    expect(find.text('Xem chỗ đứng'), findsNothing);
  });

  testWidgets('waiting, old and approximate positions say so', (tester) async {
    await _pump(tester, _state());
    expect(find.text('Đang tìm vị trí của bạn'), findsOneWidget);
    expect(find.text('Google Maps'), findsOneWidget);

    await _pump(tester, _state(me: navPoint(), stale: true));
    expect(find.text('Đang chờ cập nhật vị trí'), findsOneWidget);

    await _pump(tester, _state(me: navPoint(), coarse: true));
    expect(find.text('Vị trí gần đúng · theo đường chim bay'), findsOneWidget);
    expect(find.byKey(const Key('nav-arrow')), findsNothing);
  });

  testWidgets('approximate: the straight distance, not that of the path', (
    tester,
  ) async {
    final target = ViewpointNavTarget(
      PublicViewpoint(id: 'v', name: 'v', point: navPoint(east: 300)),
      path: SpotPath(
        id: 'p',
        name: 'p',
        line: [navPoint(), navPoint(north: 400), navPoint(east: 300)],
      ),
    );
    await _pump(tester, _state(target: target, me: navPoint()));
    expect(find.text('900 m'), findsOneWidget);
    await _pump(tester, _state(target: target, me: navPoint(), coarse: true));
    expect(find.text('300 m'), findsOneWidget);
  });

  testWidgets('a screen reader hears the distance every 100 m', (tester) async {
    final said = <String>[];
    tester.binding.defaultBinaryMessenger.setMockDecodedMessageHandler<Object?>(
      SystemChannels.accessibility,
      (message) async {
        final m = message! as Map;
        if (m['type'] == 'announce') {
          said.add((m['data'] as Map)['message'] as String);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockDecodedMessageHandler<Object?>(
            SystemChannels.accessibility,
            null,
          ),
    );
    final target = SpotNavTarget(navSpot(radiusM: 10));
    for (final m in [450, 440, 460, 380, 349, 300, 248]) {
      await _pump(
        tester,
        _state(
          target: target,
          me: navPoint(north: -m.toDouble()),
        ),
      );
    }
    expect(said, [
      'Còn 450 mét, hướng bắc',
      'Còn 350 mét, hướng bắc',
      'Còn 250 mét, hướng bắc',
    ]);
  });

  for (final brightness in Brightness.values) {
    testWidgets('320 dp at text scale 1.3 fits, ${brightness.name}', (
      tester,
    ) async {
      for (final s in [
        _state(me: navPoint()),
        _state(target: SpotNavTarget(navSpot()), me: navPoint(north: -18000)),
        _state(me: navPoint(), arrived: true),
        _state(),
      ]) {
        await _pump(
          tester,
          s,
          size: const Size(320, 640),
          textScale: 1.3,
          brightness: brightness,
          onViewpoint: () {},
        );
        expect(tester.takeException(), isNull);
        for (final b in tester.widgetList(find.byType(AppButton))) {
          expect(
            tester.getSize(find.byWidget(b)).height,
            greaterThanOrEqualTo(48),
          );
        }
      }
    });
  }
}
