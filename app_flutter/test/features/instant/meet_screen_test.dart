// S13.09: the meeting map of the customer and the photographer.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/map/meet.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/instant/meet_avatar.dart';
import 'package:photobooking/features/instant/meet_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_map_engine.dart';
import '../../support/fake_viewpoints_repository.dart';
import '../../support/fake_walk_collector.dart';
import '../../support/instant_customer_world.dart';
import '../../support/instant_work_world.dart';
import '../../support/screen_host.dart';

const _ring = [
  MapPoint(lat: 10.774, lng: 106.691),
  MapPoint(lat: 10.774, lng: 106.692),
  MapPoint(lat: 10.775, lng: 106.692),
];

/// About 55 m north of [taoDan].
const _near = MapPoint(lat: 10.775, lng: 106.6918);

InstantRequest _request([InstantStatus status = InstantStatus.arrived]) =>
    customerRequestOf(status: status, paid: true).copyWith(
      photographer: const InstantParty(id: 'p1', name: 'Minh Trí'),
    );

class _World {
  _World({
    LocationPermissionStatus status = LocationPermissionStatus.granted,
    FakeWalks? walks,
  }) : base = InstantWorld(
         extra: [...?walks?.overrides],
         location: FakeLocationRepository(status: status, position: taoDan),
       );

  final InstantWorld base;
  final engine = FakeMapEngine();
  late SharedPreferences prefs;
  final spots = FakeViewpointsRepository();

  int count(String name) => base.repo.callsOf(name).length;

  MeetPerson lastShared() =>
      base.repo.callsOf('shareMeetPoint').last.args['me']! as MeetPerson;

  Future<void> fix(WidgetTester tester, [MapPoint? at]) async {
    base.location.emit(
      LocationFix(
        lat: at?.lat ?? taoDan.lat,
        lng: at?.lng ?? taoDan.lng,
        accuracyM: 6,
        at: base.clock.now,
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  void other({
    double? heightM,
    MeetAvatar avatar = MeetAvatar.photo,
    String? avatarUrl,
    MapPoint at = _near,
    Duration ago = Duration.zero,
  }) => base.repo.emitMeetPoint(
    'req1',
    MeetPerson(
      at: at,
      accuracyM: 6,
      seenAt: base.clock.now.subtract(ago),
      heightM: heightM,
      avatar: avatar,
      avatarUrl: avatarUrl,
    ),
  );

  Future<GoRouter> pump(
    WidgetTester tester, {
    bool photographer = false,
    InstantStatus status = InstantStatus.arrived,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    base.repo.emitRequest('req1', _request(status));
    prefs = await SharedPreferences.getInstance();
    final router = GoRouter(
      initialLocation: '/before',
      routes: [
        GoRoute(
          path: '/before',
          builder: (_, _) => const Scaffold(body: Text('before')),
        ),
        GoRoute(
          path: '/meet',
          builder: (_, _) =>
              MeetScreen(requestId: 'req1', photographer: photographer),
        ),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          ...base.overrides,
          mapEngineProvider.overrideWithValue(engine),
          sharedPreferencesProvider.overrideWithValue(prefs),
          currentProfileProvider.overrideWith(
            (ref) => Stream.value(
              const UserProfile(
                uid: 'c1',
                displayName: 'Lan',
                avatarUrl: 'https://cdn.test/lan.jpg',
              ),
            ),
          ),
          viewpointsRepositoryProvider.overrideWithValue(spots),
        ],
        textScale: textScale,
      ),
    );
    unawaited(router.push('/meet'));
    await settleInstant(tester);
    return router;
  }

  Future<void> end(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }
}

String _title(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('meet-title'))).data!;

String _note(WidgetTester t) =>
    t.widget<Text>(find.byKey(const Key('meet-note'))).data!;

Future<void> _tap(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await settleInstant(t);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('opening shows me to myself and sends nothing', (tester) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    expect(w.engine.lastScene.pins.map((p) => p.id), ['me', 'meet']);
    expect(_title(tester), 'Minh Trí chưa chia sẻ vị trí');
    expect(w.count('shareMeetPoint'), 0);
    expect(w.base.location.requestCalls, 0);
    await w.end(tester);
    expect(w.count('stopMeetPoint'), 0);
  });

  testWidgets('sharing sends at most every 5 s, stopping deletes the point', (
    tester,
  ) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    expect(w.count('shareMeetPoint'), 1);
    await w.fix(tester, _near);
    expect(w.count('shareMeetPoint'), 1);
    w.base.clock.now = w.base.clock.now.add(const Duration(seconds: 5));
    await w.fix(tester, _near);
    expect(w.count('shareMeetPoint'), 2);
    expect(w.lastShared().at, _near);

    await _tap(tester, 'meet-stop');
    expect(w.count('stopMeetPoint'), 1);
    w.base.clock.now = w.base.clock.now.add(const Duration(minutes: 1));
    await w.fix(tester);
    expect(w.count('shareMeetPoint'), 2);
    expect(find.byKey(const Key('meet-share')), findsOneWidget);
    await w.end(tester);
  });

  PinFace? face(_World w, String id) =>
      w.engine.lastScene.pins.singleWhere((p) => p.id == id).face;

  testWidgets('both people show their photo, or the figure they chose', (
    tester,
  ) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    w.other(avatarUrl: 'https://cdn.test/tri.jpg');
    await settleInstant(tester);
    expect(
      face(w, 'me'),
      const PinFace(photoUrl: 'https://cdn.test/lan.jpg', initial: 'L'),
    );
    expect(face(w, 'other')?.photoUrl, 'https://cdn.test/tri.jpg');
    expect(face(w, 'meet'), isNull);

    w.other(avatar: MeetAvatar.car);
    await settleInstant(tester);
    expect(face(w, 'other'), const PinFace(icon: AppIcons.car));
    await w.end(tester);
  });

  testWidgets('a chosen figure shows at once, goes out with the next point '
      'and is kept', (tester) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await tester.tap(find.byKey(const Key('meet-share')));
    await settleInstant(tester);
    expect(w.lastShared().avatar, MeetAvatar.photo);

    await tester.tap(find.byKey(const Key('meet-avatar')));
    await settleInstant(tester);
    await tester.tap(find.byKey(const Key('meet-avatar-motorbike')));
    await settleInstant(tester);
    expect(find.byKey(const Key('meet-avatar-motorbike')), findsNothing);
    expect(face(w, 'me'), const PinFace(icon: AppIcons.motorbike));
    expect(w.prefs.getString(kMeetAvatarKey), 'motorbike');

    await w.base.wait(tester, const Duration(seconds: 10));
    await w.fix(tester);
    expect(w.lastShared().avatar, MeetAvatar.motorbike);
    await w.end(tester);
  });

  testWidgets('leaving the screen deletes the point', (tester) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    await _tap(tester, 'meet-back');
    expect(find.text('before'), findsOneWidget);
    expect(w.count('stopMeetPoint'), 1);
    await w.end(tester);
  });

  testWidgets('the background deletes the point, coming back shares again', (
    tester,
  ) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    final binding = tester.binding;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(w.count('stopMeetPoint'), 0);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(w.count('stopMeetPoint'), 1);
    await w.fix(tester);
    expect(w.count('shareMeetPoint'), 1);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleInstant(tester);
    await w.fix(tester);
    expect(w.count('shareMeetPoint'), 2);
    await w.end(tester);
  });

  testWidgets('says how far, which level, when stale and when together', (
    tester,
  ) async {
    final w = _World();
    w.spots
      ..spotHere = 's1'
      ..spots['s1'] = SpotViewpoints(
        layout: const SpotLayout(
          spotId: 's1',
          zones: [],
          floors: [
            SpotFloor(code: 'G', name: 'Mặt đất', heightM: 0),
            SpotFloor(code: 'L1', name: 'Tầng 1', heightM: 4),
          ],
          paths: [],
          attribution: '',
        ),
        viewpoints: const [],
        fetchedAt: instantNow,
        borders: const [_ring],
        architecture: const [_ring],
      );
    await w.pump(tester);
    expect(w.engine.lastScene.blocks, hasLength(1));
    expect(w.engine.lastScene.areas, hasLength(1));
    await w.fix(tester);
    await _tap(tester, 'meet-floor-G');
    w.other(heightM: 4);
    await settleInstant(tester);
    expect(_title(tester), 'Minh Trí cách bạn 60 m');
    expect(find.text('Minh Trí ở phía trên bạn 4 m.'), findsOneWidget);
    expect(w.engine.controllerCalls, ['fit']);
    // The chosen floor travels with the point.
    await _tap(tester, 'meet-share');
    expect(w.lastShared().heightM, 0);

    w.other(ago: const Duration(seconds: 40));
    await settleInstant(tester);
    expect(find.text('Đang chờ cập nhật vị trí'), findsOneWidget);

    w.other(
      at: MapPoint(lat: taoDan.lat, lng: taoDan.lng),
    );
    await settleInstant(tester);
    expect(_title(tester), 'Hai người đang ở cạnh nhau');
    expect(find.byKey(const Key('meet-directions')), findsNothing);

    // Their app was killed: no event says so, the point just gets too old.
    w.base.clock.now = w.base.clock.now.add(const Duration(seconds: 125));
    await tester.pump(const Duration(seconds: 10));
    expect(_title(tester), contains('chưa chia sẻ vị trí'));
    await w.end(tester);
  });

  testWidgets('far apart offers Google Maps', (tester) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    w.other(at: const MapPoint(lat: 10.80, lng: 106.6918));
    await settleInstant(tester);
    await _tap(tester, 'meet-directions');
    expect(w.base.launcher.opened.single.host, 'www.google.com');
    await w.end(tester);
  });

  testWidgets('a refusal is explained; allowed in Settings, sharing works', (
    tester,
  ) async {
    final w = _World(status: LocationPermissionStatus.notAsked);
    w.base.location.statusAfterRequest = LocationPermissionStatus.deniedForever;
    await w.pump(tester);
    await _tap(tester, 'meet-share');
    expect(w.base.location.requestCalls, 1);
    expect(find.text('Cho phép dùng vị trí để hai người thấy nhau.'), findsOne);
    await _tap(tester, 'meet-share');
    expect(w.base.location.openSettingsCalls, 1);

    w.base.location.status = LocationPermissionStatus.granted;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await settleInstant(tester);
    expect(find.text('Chia sẻ vị trí của tôi'), findsOneWidget);
    await _tap(tester, 'meet-share');
    await w.fix(tester);
    expect(w.count('shareMeetPoint'), 1);
    await w.end(tester);
  });

  testWidgets('the shoot starts: the screen closes and the point goes', (
    tester,
  ) async {
    final w = _World();
    await w.pump(tester, photographer: true);
    expect(_title(tester), 'Lan Anh chưa chia sẻ vị trí');
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    w.base.repo.emitRequest('req1', _request(InstantStatus.inProgress));
    await settleInstant(tester);
    expect(find.text('before'), findsOneWidget);
    expect(w.count('stopMeetPoint'), 1);
    await w.end(tester);
  });

  testWidgets('updates while it closes never take the screen under it', (
    tester,
  ) async {
    final w = _World();
    final router = await w.pump(tester);
    int depth() => router.routerDelegate.currentConfiguration.matches.length;
    router.pop();
    await settleInstant(tester);
    unawaited(router.push('/before'));
    await settleInstant(tester);
    unawaited(router.push('/meet'));
    await settleInstant(tester);
    expect(depth(), 3);
    w.base.repo.emitRequest('req1', _request(InstantStatus.inProgress));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    w.base.repo.emitRequest('req1', _request(InstantStatus.completed));
    await settleInstant(tester);
    expect(depth(), 2);
    await w.end(tester);
  });

  testWidgets('ends under another screen: leaves once that one is gone', (
    tester,
  ) async {
    final w = _World();
    final router = await w.pump(tester);
    unawaited(router.push('/before'));
    await settleInstant(tester);
    w.base.repo.emitRequest('req1', _request(InstantStatus.inProgress));
    await settleInstant(tester);
    final matches = router.routerDelegate.currentConfiguration.matches;
    expect(matches, hasLength(3));
    router.pop();
    await settleInstant(tester);
    expect(router.routerDelegate.currentConfiguration.matches, hasLength(1));
    await w.end(tester);
  });

  testWidgets('a stop that fails is said and tried again until it works', (
    tester,
  ) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    w.base.repo.failNext('stopMeetPoint', 'network');
    await _tap(tester, 'meet-stop');
    expect(w.count('stopMeetPoint'), 1);
    expect(_note(tester), contains('vẫn có thể thấy'));
    await tester.pump(const Duration(seconds: 5));
    await settleInstant(tester);
    expect(w.count('stopMeetPoint'), 2);
    expect(_note(tester), contains('Dừng là xoá ngay'));
    await tester.pump(const Duration(seconds: 30));
    expect(w.count('stopMeetPoint'), 2);
    await w.end(tester);
  });

  testWidgets('a failed stop goes on after the screen closed', (tester) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    w.base.repo.failNext('stopMeetPoint', 'network');
    await _tap(tester, 'meet-back');
    expect(w.count('stopMeetPoint'), 1);
    await tester.pump(const Duration(seconds: 5));
    expect(w.count('stopMeetPoint'), 2);
    await w.end(tester);
  });

  testWidgets('sharing again ends the retries of the stop', (tester) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    w.base.repo.failNext('stopMeetPoint', 'network');
    await _tap(tester, 'meet-stop');
    await _tap(tester, 'meet-share');
    expect(w.count('shareMeetPoint'), 2);
    await tester.pump(const Duration(seconds: 30));
    expect(w.count('stopMeetPoint'), 1);
    await w.end(tester);
  });

  testWidgets('location switched off: sharing ends and says why', (
    tester,
  ) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    w.base.location
      ..status = LocationPermissionStatus.serviceOff
      ..emitError(StateError('off'));
    await settleInstant(tester);
    expect(find.byKey(const Key('meet-stop')), findsNothing);
    expect(find.text('Mở Cài đặt'), findsOneWidget);
    expect(w.count('stopMeetPoint'), 1);
    // Back on from the quick settings: the app only went inactive.
    w.base.location.status = LocationPermissionStatus.granted;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settleInstant(tester);
    await _tap(tester, 'meet-share');
    await w.fix(tester);
    expect(w.count('shareMeetPoint'), 2);
    await w.end(tester);
  });

  testWidgets('a broken position stream is opened again', (tester) async {
    final w = _World();
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    w.base.location.emitError(StateError('lost'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    w.base.clock.now = w.base.clock.now.add(const Duration(seconds: 5));
    await w.fix(tester, _near);
    expect(w.base.location.watchCalls, 2);
    expect(w.lastShared().at, _near);
    await w.end(tester);
  });

  testWidgets('approximate location only: nothing is sent, and it says why', (
    tester,
  ) async {
    final w = _World();
    final gate = Completer<void>();
    w.base.location
      ..preciseNow = false
      ..preciseAfterAsk = false
      ..preciseGate = gate;
    await w.pump(tester);
    await w.fix(tester);
    await _tap(tester, 'meet-share');
    await w.fix(tester);
    expect(w.count('shareMeetPoint'), 0);
    gate.complete();
    await settleInstant(tester);
    await w.fix(tester);
    expect(w.count('shareMeetPoint'), 0);
    expect(_note(tester), contains('Bật vị trí chính xác'));
    await _tap(tester, 'meet-share');
    expect(w.base.location.openSettingsCalls, 1);
    await w.end(tester);
  });

  testWidgets('a fix that is kilometres wide is no position', (tester) async {
    final w = _World();
    await w.pump(tester);
    w.base.location.emit(
      const LocationFix(lat: 10.8, lng: 106.7, accuracyM: 2000),
    );
    await settleInstant(tester);
    expect(w.engine.lastScene.pins.map((p) => p.id), ['meet']);
    await w.end(tester);
  });

  for (final size in const [Size(390, 844), Size(844, 390), Size(320, 640)]) {
    testWidgets('30 floors at $size leave room for the map', (tester) async {
      final w = _World();
      w.spots
        ..spotHere = 's1'
        ..spots['s1'] = SpotViewpoints(
          layout: SpotLayout(
            spotId: 's1',
            zones: const [],
            floors: [
              for (var i = 0; i < 30; i++)
                SpotFloor(code: 'L$i', name: 'Tầng $i', heightM: i * 4.0),
            ],
            paths: const [],
            attribution: '',
          ),
          viewpoints: const [],
          fetchedAt: instantNow,
        );
      await w.pump(tester, size: size);
      await w.fix(tester);
      w.other();
      await settleInstant(tester);
      expect(tester.takeException(), isNull);
      final title = tester.getRect(find.byKey(const Key('meet-title')));
      expect(title.top, greaterThan(size.height * 0.4));
      expect(
        tester.getRect(find.byKey(const Key('meet-share'))).bottom,
        lessThanOrEqualTo(size.height),
      );
      final p = w.engine.fitPaddings.single;
      // Nobody is framed under the panel, and some map is left to frame in.
      expect(p.bottom, greaterThan(size.height - title.top));
      expect(size.height - p.vertical, greaterThan(size.height * 0.1));
      await w.end(tester);
    });
  }

  testWidgets('fits 320 dp at 1.3x text', (tester) async {
    final w = _World();
    await w.pump(tester, size: const Size(320, 640), textScale: 1.3);
    await w.fix(tester);
    w.other(at: const MapPoint(lat: 10.80, lng: 106.6918));
    await settleInstant(tester);
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<ScreenCode>(find.byType(ScreenCode)).code,
      ScreenCodes.instantMeet,
    );
    await w.end(tester);
  });

  testWidgets('S13.05 opens it only on the way and at the meet point', (
    tester,
  ) async {
    for (final (status, shown) in [
      (InstantStatus.assigned, false),
      (InstantStatus.enRoute, true),
      (InstantStatus.arrived, true),
    ]) {
      final w = InstantCustomerWorld();
      await pumpInstantFlow(tester, w, request: _request(status));
      expect(
        find.byKey(const Key('meet-open')),
        shown ? findsOneWidget : findsNothing,
        reason: '$status',
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    }
  });

  group('keeping the walk (be#226)', () {
    final chip = find.text('Đang góp đường đi');

    testWidgets('the fixes on screen are kept, shared or not, and keeping '
        'them shares nothing', (tester) async {
      final walks = FakeWalks();
      final w = _World(walks: walks);
      await w.pump(tester);
      await w.fix(tester);
      final feed = walks.collector.feeds.single;
      expect(feed.session, 'instant:req1');
      expect(feed.source, WalkSource.meetMap);
      expect(feed.fixes, hasLength(1));
      expect(chip, findsOneWidget);
      expect(w.count('shareMeetPoint'), 0);

      await _tap(tester, 'meet-share');
      await w.fix(tester, _near);
      await _tap(tester, 'meet-stop');
      await w.fix(tester);
      expect(feed.fixes, hasLength(3));
      expect(feed.closed, isFalse);
      expect(w.base.location.watchCalls, 1);

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(feed.pauses, 1);
      expect(feed.closed, isFalse);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settleInstant(tester);
      await w.fix(tester);
      expect(walks.collector.feeds, hasLength(1));
      expect(feed.fixes, hasLength(4));

      await w.end(tester);
      expect(feed.closed, isTrue);
    });

    testWidgets('not agreed: no chip, no question, the map as before', (
      tester,
    ) async {
      final walks = FakeWalks(allowed: false);
      final w = _World(walks: walks);
      await w.pump(tester);
      await w.fix(tester);
      expect(chip, findsNothing);
      expect(find.text('Góp đường đi khi dùng bản đồ?'), findsNothing);
      expect(walks.collector.feeds, isEmpty);
      expect(w.engine.lastScene.pins.map((p) => p.id), ['me', 'meet']);
      await w.end(tester);
    });

    testWidgets('location switched off ends the walk', (tester) async {
      final walks = FakeWalks();
      final w = _World(walks: walks);
      await w.pump(tester);
      w.base.location
        ..status = LocationPermissionStatus.serviceOff
        ..emitError(StateError('off'));
      await settleInstant(tester);
      expect(walks.collector.feed.closed, isTrue);
      expect(chip, findsNothing);
      await w.end(tester);
    });

    testWidgets('the chip covers no button and no panel at 320 dp and 1.3', (
      tester,
    ) async {
      final w = _World(walks: FakeWalks());
      await w.pump(tester, size: const Size(320, 640), textScale: 1.3);
      expect(tester.takeException(), isNull);
      final at = tester.getRect(find.byKey(const Key('walk-collect')));
      for (final key in [
        'meet-back',
        'meet-tilt',
        'meet-frame',
        'meet-title',
        'map-attribution',
      ]) {
        expect(
          at.overlaps(tester.getRect(find.byKey(Key(key)))),
          isFalse,
          reason: key,
        );
      }
      await w.end(tester);
    });
  });
}
