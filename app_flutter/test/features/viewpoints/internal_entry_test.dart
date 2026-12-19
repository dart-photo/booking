import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/app/viewpoint_sync_host.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/map_scene.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/internal/internal_entry.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_screen.dart';
import 'package:photobooking/features/viewpoints/viewpoints_block.dart';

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

enum _Screen { map, block, row }

class _Host {
  _Host(this.world, {this.spotId = 's1'});
  final ViewpointsWorld world;
  final String spotId;
  final visited = <String>[];

  Future<void> pump(WidgetTester tester, _Screen screen) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // A fresh provider scope for every pump.
    await tester.pumpWidget(const SizedBox());
    final spots = FakeSpotRepository()
      ..seedSpot(_spot('s1'))
      ..seedSpot(_spot('s3'));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => switch (screen) {
            _Screen.map => ViewpointMapScreen(spotId: spotId),
            _Screen.block => Scaffold(
              body: SingleChildScrollView(
                child: ViewpointsBlock(
                  spot: _spot(spotId),
                  fallback: const Text('STATIC-ROW'),
                ),
              ),
            ),
            _Screen.row => const Scaffold(
              body: SingleChildScrollView(child: InternalViewpointsRow()),
            ),
          },
        ),
        GoRoute(
          path: '/internal/viewpoints',
          builder: (_, s) {
            visited.add(s.uri.toString());
            return const Text('LIST');
          },
          routes: [
            GoRoute(
              path: 'new',
              builder: (_, s) {
                visited.add(s.uri.toString());
                return const Text('NEW');
              },
            ),
          ],
        ),
        GoRoute(
          path: '/spots/:id/map',
          builder: (_, s) {
            visited.add(s.uri.toString());
            return const Text('MAP');
          },
        ),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          ...world.overrides,
          spotRepositoryProvider.overrideWithValue(spots),
        ],
      ),
    );
    await tester.pumpAndSettle();
  }
}

Finder _text(String t) => find.text(t);

/// Sheets and loaders animate; pump a bounded time instead of settling.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('customer sees no internal element on S29.02, S29.07 and Hồ sơ', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    w.seedStaffRows();
    final h = _Host(w);
    for (final s in _Screen.values) {
      await h.pump(tester, s);
      expect(_text('Nội bộ'), findsNothing, reason: '$s');
      expect(find.byKey(const Key('vp-add')), findsNothing);
      expect(_text('Thêm chỗ đứng'), findsNothing);
      expect(find.byIcon(AppIcons.listAlt), findsNothing);
      expect(find.byKey(const Key('open-internal-viewpoints')), findsNothing);
      expect(_text('+ Thêm'), findsNothing);
    }
    expect(w.staff.calls.toSet(), {'GET /v1/me/staff-role'});
    expect(w.staff.calls.any((c) => c.contains('/v1/staff')), isFalse);
    // The customer's own map is still the customer map.
    await h.pump(tester, _Screen.map);
    expect(_text('· 8 chỗ đứng'), findsOneWidget);
  });

  testWidgets('mock parity S29.07-internal as a creator', (tester) async {
    final w = ViewpointsWorld()
      ..asCreator()
      ..seedStaffRows()
      ..queueItems(2);
    await _Host(w).pump(tester, _Screen.map);
    expect(_text('Nội bộ'), findsOneWidget);
    expect(_text('· 8 đã duyệt · 2 nháp'), findsOneWidget);
    final pins = {for (final p in w.map.lastScene.pins) p.id: p};
    expect(pins['vp_draft']!.label, 'Nháp · góc lan can');
    expect(pins['vp_draft']!.style, PinStyle.draft);
    expect(pins['vp_wait']!.label, 'Chờ duyệt');
    expect(pins['vp_wait']!.style, PinStyle.draft);
    expect(pins.containsKey('vp_other'), isFalse);
    expect(_text('2 chỗ đứng chờ mạng'), findsOneWidget);
    expect(_text('Tự gửi khi có mạng'), findsOneWidget);
    expect(_text('Xem'), findsOneWidget);
    expect(find.byIcon(AppIcons.cloudOff), findsOneWidget);
    expect(find.byIcon(AppIcons.listAlt), findsOneWidget);
    expect(_text('Thêm chỗ đứng'), findsOneWidget);
    // The only primary button of the screen.
    expect(find.byType(CtaSurface), findsOneWidget);
    expect(w.staff.calls.where((c) => c.contains('/v1/staff')), isNotEmpty);
  });

  testWidgets('the primary button and the list button open the internal '
      'screens', (tester) async {
    final w = ViewpointsWorld()
      ..asCreator()
      ..queueItems(1);
    final h = _Host(w);
    await h.pump(tester, _Screen.map);
    await tester.tap(find.byKey(const Key('vp-internal-add')));
    await tester.pumpAndSettle();
    expect(h.visited, ['/internal/viewpoints/new?spot=s1']);
  });

  testWidgets("admin also sees another creator's submitted pin, a creator "
      'does not', (tester) async {
    final admin = ViewpointsWorld()
      ..asCreator(admin: true)
      ..seedStaffRows();
    await _Host(admin).pump(tester, _Screen.map);
    final ids = [for (final p in admin.map.lastScene.pins) p.id];
    expect(ids, containsAll(['vp_draft', 'vp_wait', 'vp_other']));
    expect(_text('· 8 đã duyệt · 3 nháp'), findsOneWidget);

    final creator = ViewpointsWorld()
      ..asCreator()
      ..seedStaffRows();
    await _Host(creator).pump(tester, _Screen.map);
    expect([
      for (final p in creator.map.lastScene.pins) p.id,
    ], isNot(contains('vp_other')));
  });

  testWidgets('S29.02 shows + Thêm for a collector even with zero viewpoints', (
    tester,
  ) async {
    final w = ViewpointsWorld()..asCreator();
    final h = _Host(w, spotId: 's3');
    await h.pump(tester, _Screen.block);
    expect(_text('Chỗ đứng chụp đẹp'), findsOneWidget);
    expect(_text('+ Thêm'), findsOneWidget);
    expect(_text('STATIC-ROW'), findsOneWidget);
    await tester.tap(find.byKey(const Key('vp-add')));
    await tester.pumpAndSettle();
    expect(h.visited, ['/internal/viewpoints/new?spot=s3']);

    final customer = ViewpointsWorld();
    await _Host(customer, spotId: 's3').pump(tester, _Screen.block);
    expect(_text('Chỗ đứng chụp đẹp'), findsNothing);
    expect(_text('STATIC-ROW'), findsOneWidget);
  });

  testWidgets('S29.02 with viewpoints shows + Thêm next to the count', (
    tester,
  ) async {
    final w = ViewpointsWorld()..asCreator();
    await _Host(w).pump(tester, _Screen.block);
    expect(_text('+ Thêm'), findsOneWidget);
    expect(_text('8 chỗ'), findsOneWidget);
  });

  testWidgets('Hồ sơ row opens /internal/viewpoints', (tester) async {
    final w = ViewpointsWorld()..asCreator();
    final h = _Host(w);
    await h.pump(tester, _Screen.row);
    expect(_text('Công cụ nội bộ · Chỗ đứng chụp'), findsOneWidget);
    expect(_text('Thu thập và duyệt chỗ đứng'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-internal-viewpoints')));
    await tester.pumpAndSettle();
    expect(h.visited, ['/internal/viewpoints']);
  });

  testWidgets('needsSecondFactor row runs the TOTP sheet then shows internal '
      'mode', (tester) async {
    final w = ViewpointsWorld();
    w.staff.myRole = const MyStaffRole(
      role: 'creator',
      mfaEnrolled: true,
      stepUpRequired: true,
    );
    w.auth.totpCode = '123456';
    final h = _Host(w);
    await h.pump(tester, _Screen.row);
    expect(_text('Xác thực hai bước để mở'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-internal-viewpoints')));
    await _settle(tester);
    // The re-authentication, then the code.
    await tester.tap(find.byKey(const Key('reauth-go')));
    await _settle(tester);
    expect(_text('Nhập mã 6 số trong ứng dụng xác thực.'), findsOneWidget);
    // The server will now accept the staff session.
    w.staff.myRole = const MyStaffRole(
      role: 'creator',
      mfaEnrolled: true,
      stepUpRequired: false,
    );
    await tester.enterText(find.byKey(const Key('totp-code')), '123456');
    await _settle(tester);
    expect(_text('Thu thập và duyệt chỗ đứng'), findsOneWidget);
    expect(w.auth.reauthentications, 1);
    expect(w.engine.calls, ['resume u-me']);
  });

  testWidgets('enrolTotp row says to enrol on the admin site and opens '
      'nothing', (tester) async {
    final w = ViewpointsWorld();
    w.staff.myRole = const MyStaffRole(
      role: 'admin',
      mfaEnrolled: false,
      stepUpRequired: true,
    );
    final h = _Host(w);
    await h.pump(tester, _Screen.row);
    expect(
      _text('Bật xác thực hai bước trên trang quản trị để mở'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('open-internal-viewpoints')));
    await tester.pumpAndSettle();
    expect(h.visited, isEmpty);
    expect(find.byIcon(AppIcons.chevron), findsNothing);
    final m = ViewpointsWorld()
      ..staff.myRole = const MyStaffRole(
        role: 'admin',
        mfaEnrolled: false,
        stepUpRequired: true,
      );
    await _Host(m).pump(tester, _Screen.map);
    expect(_text('Nội bộ'), findsNothing);
  });

  testWidgets('role removed: the row keeps only a way to the local queue', (
    tester,
  ) async {
    final w = ViewpointsWorld();
    final h = _Host(w);
    await h.pump(tester, _Screen.row);
    expect(find.byKey(const Key('open-internal-viewpoints')), findsNothing);

    w.queueItems(1);
    await h.pump(tester, _Screen.row);
    expect(_text('Tài khoản không còn quyền gửi'), findsOneWidget);
    await tester.tap(find.byKey(const Key('open-internal-viewpoints')));
    await tester.pumpAndSettle();
    expect(h.visited, ['/internal/viewpoints']);
  });

  testWidgets('on the Firebase backend nothing internal appears and nothing '
      'throws', (tester) async {
    final w = ViewpointsWorld(enabled: false)
      ..asCreator()
      ..seedStaffRows()
      ..queueItems(2);
    final h = _Host(w);
    for (final s in [_Screen.row, _Screen.block]) {
      await h.pump(tester, s);
      expect(find.byKey(const Key('open-internal-viewpoints')), findsNothing);
      expect(find.byKey(const Key('vp-add')), findsNothing);
    }
    expect(w.staff.calls, isEmpty);
    expect(tester.takeException(), isNull);
  });

  group('ViewpointSyncHost', () {
    Future<void> pumpHost(WidgetTester tester, ViewpointsWorld w) async {
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: w.overrides,
          child: const ViewpointSyncHost(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    testWidgets('starts and resumes the engine for a collector', (
      tester,
    ) async {
      final w = ViewpointsWorld()..asCreator();
      await pumpHost(tester, w);
      expect(w.engine.calls, ['start u-me', 'resume u-me']);
    });

    testWidgets('an account switch never starts the queue with the previous '
        "user's role", (tester) async {
      final w = ViewpointsWorld()..asCreator();
      await pumpHost(tester, w);
      expect(w.engine.calls, ['start u-me', 'resume u-me']);
      w.engine.calls.clear();
      // A customer signs in on the same device.
      w.staff
        ..uid = 'fake-1'
        ..myRole = const MyStaffRole(
          role: null,
          mfaEnrolled: false,
          stepUpRequired: false,
        );
      await tester.runAsync(
        () => w.auth.registerWithEmail('b@x.vn', 'password1', 'B'),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(w.engine.calls, ['stop']);
    });

    testWidgets('needsSecondFactor starts it without resuming', (tester) async {
      final w = ViewpointsWorld();
      w.staff.myRole = const MyStaffRole(
        role: 'creator',
        mfaEnrolled: true,
        stepUpRequired: true,
      );
      await pumpHost(tester, w);
      expect(w.engine.calls, ['start u-me']);
    });

    testWidgets('a customer stops the engine (nothing to send)', (
      tester,
    ) async {
      final w = ViewpointsWorld();
      await pumpHost(tester, w);
      expect(w.engine.calls, ['stop']);
    });

    testWidgets('on the Firebase backend the engine is never read', (
      tester,
    ) async {
      final w = ViewpointsWorld(enabled: false)..asCreator();
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            ...w.withoutLocation,
            ...w.authOverrides,
            viewpointSyncEngineProvider.overrideWith(
              (ref) => throw StateError('engine read'),
            ),
            appResumeSignalProvider.overrideWith(
              (ref) => throw StateError('signal read'),
            ),
          ],
          child: const ViewpointSyncHost(
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: SizedBox(),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(tester.takeException(), isNull);
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.inactive,
      );
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
      expect(tester.takeException(), isNull);
      expect(w.staff.calls, isEmpty);
    });

    testWidgets('an app resume reaches the engine through the signal', (
      tester,
    ) async {
      final w = ViewpointsWorld()..asCreator();
      late WidgetRef captured;
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: w.overrides,
          child: ViewpointSyncHost(
            child: Consumer(
              builder: (context, ref, _) {
                captured = ref;
                return const SizedBox();
              },
            ),
          ),
        ),
      );
      await tester.pump();
      var resumes = 0;
      final sub = captured
          .read(appResumeSignalProvider)
          .stream
          .listen((_) => resumes++);
      addTearDown(sub.cancel);
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.inactive,
      );
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      );
      await tester.pump();
      expect(resumes, 1);
    });
  });
}
