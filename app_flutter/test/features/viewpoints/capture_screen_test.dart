import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/internal/capture_controller.dart';
import 'package:photobooking/features/viewpoints/internal/capture_screen.dart';

import '../../support/capture_world.dart';
import '../../support/screen_host.dart';

const _args = CaptureArgs(spotId: 's1');

Future<void> _frames(WidgetTester tester, [int n = 8]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<CaptureWorld> _pump(
  WidgetTester tester, {
  CaptureArgs args = _args,
  void Function(CaptureWorld)? seed,
  Future<void> Function(CaptureWorld)? seedAsync,
}) async {
  final w = CaptureWorld();
  seed?.call(w);
  if (seedAsync != null) await tester.runAsync(() => seedAsync(w));
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.reset();
    w.dispose();
  });
  final router = GoRouter(
    initialLocation: '/capture',
    routes: [
      GoRoute(
        path: '/capture',
        builder: (_, _) => CaptureScreen(args: args),
      ),
      GoRoute(
        path: '/internal/viewpoints',
        builder: (_, _) => const Scaffold(key: Key('my-viewpoints')),
      ),
    ],
  );
  await tester.pumpWidget(
    screenRouterApp(router: router, overrides: w.overrides),
  );
  await _frames(tester);
  return w;
}

CaptureController _notifier(WidgetTester tester, [CaptureArgs args = _args]) =>
    ProviderScope.containerOf(tester.element(find.byType(CaptureScreen)))
        .read(captureControllerProvider(args).notifier);

CaptureState _state(WidgetTester tester, [CaptureArgs args = _args]) =>
    ProviderScope.containerOf(tester.element(find.byType(CaptureScreen)))
        .read(captureControllerProvider(args));

Future<void> _addPhotos(WidgetTester tester, CaptureWorld w, int n) async {
  for (var i = 0; i < n; i++) {
    w.picker.cameraAnswers.add(w.photo());
    await tester.runAsync(_notifier(tester).addFromCamera);
    await tester.pump();
  }
}

bool _submitEnabled(WidgetTester tester) =>
    tester.widget<AppButton>(find.byKey(const Key('submit'))).onPressed != null;

void main() {
  testWidgets('mock parity S29.09', (tester) async {
    final w = await _pump(
      tester,
      seed: (w) {
        w.staff.seed(serverRow('vp_cv', point: northOf(capturePoint, 22)));
        w.staff.elevationOf = (_) => 1418.2;
      },
    );
    w.compass.emit(225);
    w.location.emit(fixAt(capturePoint, 6));
    await _addPhotos(tester, w, 2);
    await _frames(tester, 10);
    for (final t in [
      'Thêm chỗ đứng',
      'Nội bộ',
      'GPS ±6 m',
      '© OpenStreetMap · OpenFreeMap',
      'Trong phạm vi Bà Nà Hills',
      'Khu: Cầu Vàng · Debay',
      '≈ 1.418 m',
      'Hướng 225° · Tây nam',
      'Ảnh',
      '2/6',
      'Chụp thêm',
    ]) {
      expect(find.text(t), findsOneWidget, reason: t);
    }
    expect(
      find.text(
        'Có chỗ đứng đã duyệt cách 22 m: Cầu Vàng · đầu cầu phía tây. '
        'Thêm nếu đây là góc khác.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    final scene = w.map.lastScene;
    expect(scene.pins.map((p) => p.label), contains('Đã có · 22 m'));
    expect(scene.pins.where((p) => p.style == PinStyle.gps), hasLength(1));
    expect(scene.circles.single.radiusM, 6);
    expect(find.byKey(const Key('chip-gps')), findsOneWidget);
  });

  testWidgets('mock parity S29.09-more', (tester) async {
    final w = await _pump(tester);
    w.location.emit(fixAt(capturePoint, 6));
    await _frames(tester, 3);
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -900),
    );
    await tester.pump();
    for (final t in [
      'Tên chỗ đứng',
      'Mô tả',
      'Giờ đẹp',
      'Bình minh',
      'Sáng',
      'Trưa',
      'Chiều',
      'Hoàng hôn',
      'Tối',
      'Cần vé vào cổng',
      'Lối đi · không bắt buộc',
      'VD: đi qua cổng hầm rượu Debay',
      'Tránh chụp rõ mặt người khác. Khách chỉ thấy sau khi admin duyệt.',
      'Lưu nháp',
      'Gửi duyệt',
    ]) {
      expect(find.text(t, findRichText: true), findsOneWidget, reason: t);
    }
    expect(
      find.textContaining('Tháng đẹp', findRichText: true),
      findsOneWidget,
    );
    expect(
      find.textContaining('· bỏ trống là cả năm', findRichText: true),
      findsOneWidget,
    );
    for (var m = 1; m <= 12; m++) {
      expect(
        find.descendant(
          of: find.byKey(Key('month-$m')),
          matching: find.text('$m'),
        ),
        findsOneWidget,
        reason: 'month $m',
      );
    }
    expect(find.byType(AppButton), findsNWidgets(2));
    expect(find.widgetWithText(AppButton, 'Gửi duyệt'), findsOneWidget);
    expect(find.widgetWithText(AppButton, 'Lưu nháp'), findsOneWidget);
    // Nothing is selected or on yet.
    expect(
      tester.widget<Switch>(find.byType(Switch)).value,
      isFalse,
      reason: 'Cần vé vào cổng defaults to off',
    );
  });

  testWidgets('no button mentions OSM', (tester) async {
    await _pump(tester);
    expect(
      find.descendant(
        of: find.byType(AppButton),
        matching: find.textContaining('OSM'),
      ),
      findsNothing,
    );
    expect(find.textContaining('Dùng vị trí OSM'), findsNothing);
  });

  testWidgets('weak GPS shows the orange chip text', (tester) async {
    final w = await _pump(tester);
    w.location.emit(fixAt(capturePoint, 32));
    await _frames(tester, 3);
    expect(find.text('GPS ±32 m · kéo bản đồ để đặt đúng chỗ'), findsOneWidget);
  });

  testWidgets('after a drag the GPS chip is gone', (tester) async {
    final w = await _pump(tester);
    w.location.emit(fixAt(capturePoint, 6));
    await _frames(tester, 3);
    expect(find.byKey(const Key('chip-gps')), findsOneWidget);
    w.map.sceneIdle(
      MapViewport(
        bounds: GeoBounds.around(northOf(capturePoint, 15), 20),
        zoom: 18,
      ),
    );
    await _frames(tester, 2);
    expect(find.byKey(const Key('chip-gps')), findsNothing);
    expect(_state(tester).accuracyM, isNull);
    expect(_state(tester).pinMoved, isTrue);
  });

  testWidgets('with GPS denied the first drag places the pin', (tester) async {
    final w = await _pump(tester);
    // The first idle of the map is on the spot centre: not a placement.
    w.map.sceneIdle(
      MapViewport(bounds: GeoBounds.around(capturePoint, 60), zoom: 18),
    );
    await _frames(tester, 2);
    expect(_state(tester).point, isNull);
    expect(find.byKey(const Key('chip-range')), findsNothing);
    w.map.sceneIdle(
      MapViewport(
        bounds: GeoBounds.around(northOf(capturePoint, 25), 20),
        zoom: 18,
      ),
    );
    await _frames(tester, 2);
    expect(_state(tester).point, isNotNull);
    expect(_state(tester).accuracyM, isNull);
    expect(find.text('Trong phạm vi Bà Nà Hills'), findsOneWidget);
    await _addPhotos(tester, w, 1);
    await tester.enterText(find.byKey(const Key('field-name')), 'Góc lan can');
    await _frames(tester, 2);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('the map idling on the pin is not a drag', (tester) async {
    final w = await _pump(tester);
    w.location.emit(fixAt(capturePoint, 6));
    await _frames(tester, 3);
    w.map.sceneIdle(
      MapViewport(bounds: GeoBounds.around(capturePoint, 60), zoom: 18),
    );
    await _frames(tester, 2);
    expect(_state(tester).pinMoved, isFalse);
    expect(find.byKey(const Key('chip-gps')), findsOneWidget);
  });

  testWidgets('an idle that follows our own GPS camera move is not a drag', (
    tester,
  ) async {
    final w = await _pump(tester);
    // The map is framed once its first idle came.
    w.map.sceneIdle(
      MapViewport(bounds: GeoBounds.around(capturePoint, 60), zoom: 18),
    );
    await _frames(tester, 2);
    final first = northOf(capturePoint, 3);
    final second = northOf(capturePoint, 9);
    w.location.emit(fixAt(first, 6));
    await _frames(tester, 2);
    // A newer fix moves the pin on before the first move has settled.
    w.location.emit(fixAt(second, 6));
    await _frames(tester, 2);
    expect(w.map.moves, hasLength(2));
    // The idle of the first move arrives: the pin is 6 m from its centre.
    w.map.sceneIdle(MapViewport(bounds: GeoBounds.around(first, 20), zoom: 18));
    await _frames(tester, 2);
    expect(_state(tester).pinMoved, isFalse);
    expect(_state(tester).accuracyM, isNotNull);
    expect(find.byKey(const Key('chip-gps')), findsOneWidget);
    // A real drag away still counts.
    w.map.sceneIdle(
      MapViewport(
        bounds: GeoBounds.around(northOf(capturePoint, 40), 20),
        zoom: 18,
      ),
    );
    await _frames(tester, 2);
    expect(_state(tester).pinMoved, isTrue);
  });

  testWidgets(
    'a resume while asking, or without a pause, asks no second time',
    (tester) async {
      final gate = Completer<void>();
      final w = await _pump(
        tester,
        seed: (w) => w.location
          ..preciseNow = false
          ..preciseAfterAsk = false
          ..preciseGate = gate,
      );
      final binding = TestWidgetsFlutterBinding.instance;
      void lifecycle(List<AppLifecycleState> states) {
        for (final s in states) {
          binding.handleAppLifecycleStateChanged(s);
        }
      }

      expect(w.location.preciseAsks, 1);
      // The OS alert itself goes inactive then resumed while we wait for it.
      lifecycle([AppLifecycleState.inactive, AppLifecycleState.resumed]);
      await _frames(tester, 2);
      expect(w.location.preciseAsks, 1);
      expect(w.location.watchCalls, 0);
      gate.complete();
      await _frames(tester, 2);
      expect(w.location.watchCalls, 1);
      lifecycle([AppLifecycleState.inactive, AppLifecycleState.resumed]);
      await _frames(tester, 2);
      expect(w.location.preciseAsks, 1);
      expect(w.location.watchCalls, 1);
      // A real trip to the background ends the temporary grant: ask once more.
      lifecycle([
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]);
      await _frames(tester, 2);
      lifecycle([
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]);
      await _frames(tester, 3);
      expect(w.location.preciseAsks, 2);
      expect(w.location.watchCalls, 2);
    },
  );

  testWidgets('a GPS move whose idle comes late is still ours', (tester) async {
    final w = await _pump(tester);
    w.map.sceneIdle(
      MapViewport(bounds: GeoBounds.around(capturePoint, 60), zoom: 18),
    );
    await _frames(tester, 2);
    final a = northOf(capturePoint, 3);
    final b = northOf(capturePoint, 9);
    final c = northOf(capturePoint, 15);
    MapViewport at(MapPoint p) =>
        MapViewport(bounds: GeoBounds.around(p, 20), zoom: 18);
    w.location.emit(fixAt(a, 6));
    await _frames(tester, 2);
    w.location.emit(fixAt(b, 6));
    await _frames(tester, 2);
    w.map.sceneIdle(at(a));
    await _frames(tester, 2);
    w.location.emit(fixAt(c, 6));
    await _frames(tester, 2);
    expect(w.map.moves, hasLength(3));
    // The idle of move B arrives after move C started.
    w.map.sceneIdle(at(b));
    await _frames(tester, 2);
    expect(_state(tester).pinMoved, isFalse);
    expect(_state(tester).accuracyM, isNotNull);
  });

  testWidgets('approximate location: asks for full accuracy, then hints', (
    tester,
  ) async {
    final w = await _pump(
      tester,
      seed: (w) => w.location
        ..preciseNow = false
        ..preciseAfterAsk = false,
    );
    expect(w.location.preciseAsks, 1);
    expect(find.byKey(const Key('capture-reduced')), findsOneWidget);
    expect(
      find.textContaining('Vị trí chính xác', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('full accuracy granted by the ask: no hint', (tester) async {
    final w = await _pump(tester, seed: (w) => w.location.preciseNow = false);
    expect(w.location.preciseAsks, 1);
    expect(find.byKey(const Key('capture-reduced')), findsNothing);
  });

  testWidgets('precise location: no hint', (tester) async {
    await _pump(tester);
    expect(find.byKey(const Key('capture-reduced')), findsNothing);
  });

  testWidgets('outside range shows Ngoài phạm vi and Gửi duyệt is off', (
    tester,
  ) async {
    final w = await _pump(tester);
    w.location.emit(fixAt(northOf(capturePoint, 1400), 6));
    await _frames(tester, 3);
    await _addPhotos(tester, w, 1);
    await tester.enterText(find.byKey(const Key('field-name')), 'Góc lan can');
    await _frames(tester, 2);
    expect(find.text('Ngoài phạm vi Bà Nà Hills'), findsOneWidget);
    expect(find.text('Trong phạm vi Bà Nà Hills'), findsNothing);
    expect(_submitEnabled(tester), isFalse);
  });

  testWidgets('a valid form enables Gửi duyệt', (tester) async {
    final w = await _pump(tester);
    w.location.emit(fixAt(capturePoint, 6));
    await _frames(tester, 3);
    expect(_submitEnabled(tester), isFalse);
    await _addPhotos(tester, w, 1);
    await tester.enterText(find.byKey(const Key('field-name')), 'Góc lan can');
    await _frames(tester, 2);
    expect(_submitEnabled(tester), isTrue);
  });

  testWidgets('contact in the name shows the contact error', (tester) async {
    await _pump(tester);
    await tester.enterText(
      find.byKey(const Key('field-name')),
      'Gọi 0903123456',
    );
    await _frames(tester, 2);
    expect(
      find.text('Không ghi số điện thoại, email, link hay Zalo.'),
      findsOneWidget,
    );
  });

  testWidgets('opened outside a spot starts with Chọn điểm chụp', (
    tester,
  ) async {
    final w = await _pump(
      tester,
      args: const CaptureArgs(),
      seed: (w) => w.staff.spotHits = [
        StaffSpotHit(
          id: 's_far',
          name: 'Hồ Tây',
          city: 'Hà Nội',
          areaCode: 'hn',
          point: northOf(capturePoint, 30000),
          radiusM: 500,
        ),
        const StaffSpotHit(
          id: 's1',
          name: 'Bà Nà Hills',
          city: 'Đà Nẵng',
          areaCode: 'dn',
          point: capturePoint,
          radiusM: 1000,
        ),
      ],
    );
    expect(find.text('Chọn điểm chụp'), findsOneWidget);
    w.location.emit(fixAt(northOf(capturePoint, 50), 6));
    await _frames(tester, 6);
    final near = tester.getTopLeft(find.byKey(const Key('spot-s1'))).dy;
    final far = tester.getTopLeft(find.byKey(const Key('spot-s_far'))).dy;
    expect(near, lessThan(far), reason: 'the nearest spot is first');
    await tester.tap(find.byKey(const Key('spot-s1')));
    await _frames(tester, 8);
    expect(find.text('Chọn điểm chụp'), findsNothing);
    expect(find.text('Tên chỗ đứng'), findsOneWidget);
    expect(find.text('Trong phạm vi Bà Nà Hills'), findsOneWidget);
  });

  testWidgets('toast Đã lưu, sẽ gửi khi có mạng when offline', (tester) async {
    final w = await _pump(tester);
    w.location.emit(fixAt(capturePoint, 6));
    await _frames(tester, 3);
    await _addPhotos(tester, w, 1);
    await tester.enterText(find.byKey(const Key('field-name')), 'Góc lan can');
    await _frames(tester, 2);
    await tester.ensureVisible(find.byKey(const Key('submit')));
    await tester.tap(find.byKey(const Key('submit')));
    // The queue writes to disk: each step needs real time, then a frame.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Đã lưu, sẽ gửi khi có mạng'), findsOneWidget);
    expect(w.engine.calls, contains('poke'));
    expect(find.byKey(const Key('my-viewpoints')), findsOneWidget);
    final items = await tester.runAsync(() => w.store.list('u-me'));
    expect(items, hasLength(1));
  });

  testWidgets('adding a photo opens the camera / gallery sheet', (
    tester,
  ) async {
    await _pump(tester);
    await tester.ensureVisible(find.byKey(const Key('add-photo')));
    await tester.tap(find.byKey(const Key('add-photo')));
    await _frames(tester, 4);
    expect(find.text('Chụp ảnh'), findsOneWidget);
    expect(find.text('Chọn từ thư viện'), findsOneWidget);
  });

  testWidgets('tapping the heading chip takes the direction again', (
    tester,
  ) async {
    final w = await _pump(tester);
    w.compass.emit(225);
    await _frames(tester, 2);
    w.compass.emit(90);
    await _frames(tester, 2);
    expect(find.text('Hướng 225° · Tây nam'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('chip-heading')));
    await tester.tap(find.byKey(const Key('chip-heading')));
    await _frames(tester, 2);
    expect(find.text('Hướng 90° · Đông'), findsOneWidget);
  });

  testWidgets('a queued item being sent shows why it cannot be edited', (
    tester,
  ) async {
    final item = QueueItem(
      clientId: 'c-busy',
      ownerUid: 'u-me',
      kind: QueueKind.create,
      spotId: 's1',
      spotName: 'Bà Nà Hills',
      fields: ViewpointFields(
        name: 'Đang gửi',
        point: capturePoint,
        capturedAt: DateTime.utc(2026, 11, 28, 9),
      ),
      photos: const [],
      submit: true,
      step: QueueStep.photos,
      state: QueueState.queued,
      nextAttemptAt: DateTime.utc(2026, 12, 1),
      createdAt: DateTime.utc(2026, 12, 1),
      updatedAt: DateTime.utc(2026, 12, 1),
    );
    await _pump(
      tester,
      args: const CaptureArgs(viewpointId: 'c-busy'),
      seedAsync: (w) => w.store.put(item),
    );
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Sửa chỗ đứng'), findsOneWidget);
    expect(find.byKey(const Key('capture-locked')), findsOneWidget);
    expect(find.text('Đang gửi'), findsOneWidget);
    expect(_submitEnabled(tester), isFalse);
  });
}
