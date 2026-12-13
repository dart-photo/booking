// test/features/spots/checkin_timeline_screen_test.dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/checkins/checkin_providers.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/checkins/fake_checkin_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/profile/checkin_timeline_section.dart';
import 'package:photobooking/features/spots/checkin_timeline_analytics.dart';
import 'package:photobooking/features/spots/checkin_timeline_screen.dart';

import '../../support/fake_map_engine.dart';
import '../../support/screen_host.dart';

const _dalat = FakeCheckinSpot(
  id: 's1',
  name: 'Đồi chè Cầu Đất',
  city: 'Đà Lạt',
  lat: 11.86,
  lng: 108.57,
  seasonMonths: [11, 12],
);
const _songHong = FakeCheckinSpot(
  id: 's2',
  name: 'Bãi đá sông Hồng',
  city: 'Hà Nội',
  lat: 21.06,
  lng: 105.85,
  seasonMonths: [10],
);
const _muCangChai = FakeCheckinSpot(
  id: 's3',
  name: 'Mù Cang Chải',
  city: 'Yên Bái',
  lat: 21.85,
  lng: 104.09,
);

/// The S29.12 mock's rows, plus one taken late on 30/09 UTC, which is 01/10
/// in Vietnam: it belongs to "Tháng 10".
FakeCheckinWorld _world({bool seed = true}) {
  final w = FakeCheckinWorld(now: () => DateTime.utc(2026, 12, 12, 9));
  for (final s in [_dalat, _songHong, _muCangChai]) {
    w.spots[s.id] = s;
  }
  if (!seed) return w;
  w.checkins.addAll([
    FakeCheckin(
      id: 'c1',
      userId: 'u1',
      spotId: 's1',
      takenAt: DateTime.utc(2026, 12, 12, 2),
      source: CheckinSource.post,
      postId: 'p1',
      imageUrl: 'https://img.test/p1.jpg',
    ),
    FakeCheckin(
      id: 'c2',
      userId: 'u1',
      spotId: 's3',
      takenAt: DateTime.utc(2026, 12, 3, 2),
      source: CheckinSource.handover,
    ),
    FakeCheckin(
      id: 'c3',
      userId: 'u1',
      spotId: 's2',
      takenAt: DateTime.utc(2026, 10, 18, 2),
      source: CheckinSource.post,
      postId: 'p3',
      imageUrl: 'https://img.test/p3.jpg',
    ),
    FakeCheckin(
      id: 'c5',
      userId: 'u1',
      spotId: 's2',
      takenAt: DateTime.utc(2026, 9, 30, 18),
      source: CheckinSource.post,
      postId: 'p5',
      imageUrl: 'https://img.test/p5.jpg',
    ),
    FakeCheckin(
      id: 'c4',
      userId: 'u1',
      spotId: 's1',
      takenAt: DateTime.utc(2025, 11, 9, 2),
      source: CheckinSource.post,
      postId: 'p4',
      imageUrl: 'https://img.test/p4.jpg',
    ),
  ]);
  return w;
}

void _addMany(FakeCheckinWorld w, int n, {String user = 'u1'}) {
  for (var i = 0; i < n; i++) {
    w.checkins.add(
      FakeCheckin(
        id: 'm${i.toString().padLeft(3, '0')}',
        userId: user,
        spotId: 's${1 + i % 3}',
        takenAt: DateTime.utc(2026, 11, 1).subtract(Duration(days: i)),
        source: CheckinSource.post,
        postId: 'mp$i',
        imageUrl: 'https://img.test/m$i.jpg',
      ),
    );
  }
}

/// Counts the timeline calls and their limits.
class _CountingCheckins extends FakeCheckinRepository {
  _CountingCheckins({required super.world});

  final limits = <int>[];

  @override
  Future<TimelinePage> myCheckins({String? cursor, int limit = 20}) {
    limits.add(limit);
    return super.myCheckins(cursor: cursor, limit: limit);
  }
}

class _FailingSave extends FakeCheckinRepository {
  _FailingSave({required super.world});

  @override
  Future<void> setTimelinePublic(bool value) async =>
      throw const CheckinError('network');
}

class _Hanging extends FakeCheckinRepository {
  _Hanging({required super.world});

  final gate = Completer<TimelinePage>();

  @override
  Future<TimelinePage> myCheckins({String? cursor, int limit = 20}) =>
      gate.future;
}

class _Broken extends FakeCheckinRepository {
  _Broken({required super.world});

  var fail = true;

  @override
  Future<TimelinePage> myCheckins({String? cursor, int limit = 20}) async {
    if (fail) throw const CheckinError('network');
    return super.myCheckins(cursor: cursor, limit: limit);
  }
}

Finder _row(String id) => find.byKey(Key('checkin-row-$id'));

void main() {
  late FakeMapEngine engine;
  late List<(String, Map<String, Object>)> events;
  setUp(() {
    engine = FakeMapEngine();
    events = [];
  });

  void usePhone(WidgetTester tester, {double width = 390, double height = 1400}) {
    tester.view.physicalSize = Size(width, height);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> pump(
    WidgetTester tester,
    CheckinRepository repo, {
    Widget screen = const CheckinTimelineScreen(),
    Brightness brightness = Brightness.dark,
    double textScale = 1.0,
    bool settle = true,
    UserRole role = UserRole.photographer,
  }) async {
    Widget stub(BuildContext _, GoRouterState s) =>
        Scaffold(body: Text('stub ${s.uri}'));
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => screen),
        for (final p in [
          '/spots/:id',
          '/p/:id',
          '/action',
          '/u/:uid/checkins',
        ])
          GoRoute(path: p, builder: stub),
      ],
    );
    final w = repo is FakeCheckinRepository ? repo.world : null;
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        brightness: brightness,
        textScale: textScale,
        overrides: [
          checkinRepositoryProvider.overrideWithValue(repo),
          currentProfileProvider.overrideWith(
            (ref) => Stream.value(
              UserProfile(uid: 'u1', role: role, displayName: 'Lan'),
            ),
          ),
          mapEngineProvider.overrideWithValue(engine),
          checkinTimelineAnalyticsProvider.overrideWithValue(
            (name, params) => events.add((name, params)),
          ),
          checkinSpotLocatorProvider.overrideWithValue(
            (ids) async => {
              for (final id in ids)
                if (w?.spots[id] case final s?)
                  id: MapPoint(lat: s.lat, lng: s.lng),
            },
          ),
        ],
      ),
    );
    settle ? await tester.pumpAndSettle() : await tester.pump();
  }

  group('list', () {
    testWidgets('groups by year then month, newest first, each row with spot, '
        'date · city, "Đúng mùa" and its photo', (tester) async {
      usePhone(tester);
      await pump(tester, FakeCheckinRepository(world: _world()));

      expect(find.text('Dòng thời gian'), findsOneWidget);
      final y2026 = tester.getTopLeft(find.text('2026')).dy;
      final dec = tester.getTopLeft(find.text('Tháng 12')).dy;
      final oct = tester.getTopLeft(find.text('Tháng 10')).dy;
      final y2025 = tester.getTopLeft(find.text('2025')).dy;
      final nov = tester.getTopLeft(find.text('Tháng 11')).dy;
      expect(y2026 < dec && dec < oct && oct < y2025 && y2025 < nov, isTrue);
      expect(find.text('2 lần'), findsNWidgets(2), reason: 'Tháng 12, Tháng 10');
      expect(find.text('1 lần'), findsOneWidget, reason: 'Tháng 11/2025');

      final rows = ['c1', 'c2', 'c3', 'c5', 'c4'];
      for (var i = 1; i < rows.length; i++) {
        expect(
          tester.getTopLeft(_row(rows[i - 1])).dy,
          lessThan(tester.getTopLeft(_row(rows[i])).dy),
        );
      }
      expect(find.text('12/12/2026 · Đà Lạt'), findsOneWidget);
      // 18:00 UTC on 30/09 is 01:00 on 01/10 in Vietnam.
      expect(find.text('01/10/2026 · Hà Nội'), findsOneWidget);
      expect(find.text('09/11/2025 · Đà Lạt'), findsOneWidget);

      // In season: c1, c3, c5, c4; the out-of-season handover has no label
      // and no season name at all.
      expect(find.text('Đúng mùa'), findsNWidgets(4));
      expect(
        find.descendant(of: _row('c2'), matching: find.text('Đúng mùa')),
        findsNothing,
      );
      for (final season in ['Xuân', 'Hạ', 'Thu', 'Đông', 'Mùa xuân', 'Mùa thu']) {
        expect(find.textContaining(season), findsNothing);
      }

      expect(
        find.descendant(
          of: _row('c1'),
          matching: find.byKey(const Key('checkin-photo-c1')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('a handover row has no photo: camera icon and "Buổi chụp có thợ"',
        (tester) async {
      usePhone(tester);
      await pump(tester, FakeCheckinRepository(world: _world()));
      expect(
        find.descendant(of: _row('c2'), matching: find.text('Buổi chụp có thợ')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: _row('c2'), matching: find.byIcon(AppIcons.camera)),
        findsOneWidget,
      );
      expect(find.byKey(const Key('checkin-photo-c2')), findsNothing);
      expect(find.text('Buổi chụp có thợ'), findsOneWidget);
    });

    testWidgets('tapping a row opens S29.02', (tester) async {
      usePhone(tester);
      await pump(tester, FakeCheckinRepository(world: _world()));
      await tester.tap(find.text('Mù Cang Chải'));
      await tester.pumpAndSettle();
      expect(find.text('stub /spots/s3'), findsOneWidget);
    });

    testWidgets('tapping the photo opens the post (S02.02)', (tester) async {
      usePhone(tester);
      await pump(tester, FakeCheckinRepository(world: _world()));
      await tester.tap(find.byKey(const Key('checkin-photo-c1')));
      await tester.pumpAndSettle();
      expect(find.text('stub /p/p1'), findsOneWidget);
    });

    testWidgets('loads 20 at a time and the next page near the end', (
      tester,
    ) async {
      usePhone(tester, height: 800);
      final w = _world(seed: false);
      _addMany(w, 25);
      final repo = _CountingCheckins(world: w);
      await pump(tester, repo);
      expect(repo.limits, [20]);
      expect(_row('m024'), findsNothing);
      await tester.scrollUntilVisible(
        _row('m024'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(repo.limits, [20, 20]);
      expect(_row('m024'), findsOneWidget);
    });

    testWidgets('the oldest month has no count while more pages may hold it', (
      tester,
    ) async {
      usePhone(tester, height: 800);
      final w = _world(seed: false);
      // 01/11, then 24 days of October: the first page holds 19 of them.
      _addMany(w, 25);
      final repo = _CountingCheckins(world: w);
      await pump(tester, repo);
      expect(find.text('1 lần'), findsOneWidget, reason: 'Tháng 11 is whole');
      expect(find.text('Tháng 10'), findsOneWidget);
      expect(find.text('19 lần'), findsNothing);
      expect(find.textContaining(RegExp(r'^\d+ lần$')), findsOneWidget);
      await tester.scrollUntilVisible(
        _row('m024'),
        400,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Tháng 10'),
        -400,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('24 lần'), findsOneWidget, reason: 'no page left');
    });

    testWidgets('while loading: skeleton rows', (tester) async {
      usePhone(tester);
      final repo = _Hanging(world: _world());
      await pump(tester, repo, settle: false);
      await tester.pump();
      expect(find.byKey(const Key('checkin-skeleton')), findsOneWidget);
      repo.gate.complete(const TimelinePage(items: [], next: null));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('checkin-skeleton')), findsNothing);
    });

    testWidgets('a network error shows a card with "Thử lại" that loads again',
        (tester) async {
      usePhone(tester);
      final repo = _Broken(world: _world());
      await pump(tester, repo);
      expect(find.byKey(const Key('error-retry')), findsOneWidget);
      repo.fail = false;
      await tester.tap(find.byKey(const Key('error-retry')));
      await tester.pumpAndSettle();
      expect(_row('c1'), findsOneWidget);
    });
  });

  group('empty and private', () {
    testWidgets('empty for a customer: own copy and "Tìm thợ ảnh"', (
      tester,
    ) async {
      usePhone(tester);
      await pump(
        tester,
        FakeCheckinRepository(world: _world(seed: false)),
        role: UserRole.customer,
      );
      expect(find.text('Mỗi buổi chụp đã nhận ảnh sẽ hiện ở đây.'), findsOneWidget);
      expect(find.textContaining('Đăng bài'), findsNothing);
      await tester.tap(find.text('Tìm thợ ảnh'));
      await tester.pumpAndSettle();
      expect(find.text('stub /action'), findsOneWidget);
    });

    testWidgets('empty for a photographer: the exact copy and "Đăng bài" → S10.01', (tester) async {
      usePhone(tester);
      await pump(tester, FakeCheckinRepository(world: _world(seed: false)));
      expect(
        find.text('Bạn chưa có điểm chụp nào. Đăng bài gắn điểm để bắt đầu.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Đăng bài'));
      await tester.pumpAndSettle();
      expect(find.text('stub /action'), findsOneWidget);
    });

    testWidgets('another user\'s private timeline only says it is not public',
        (tester) async {
      usePhone(tester);
      final w = _world();
      _addMany(w, 3, user: 'u2');
      await pump(
        tester,
        FakeCheckinRepository(world: w),
        screen: const CheckinTimelineScreen(uid: 'u2'),
      );
      expect(find.text('Dòng thời gian này không công khai.'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      expect(_row('m000'), findsNothing);
    });

    testWidgets('another user\'s public timeline: rows, no switch', (
      tester,
    ) async {
      usePhone(tester);
      final w = _world();
      _addMany(w, 3, user: 'u2');
      w.timelinePublic['u2'] = true;
      await pump(
        tester,
        FakeCheckinRepository(world: w),
        screen: const CheckinTimelineScreen(uid: 'u2'),
      );
      expect(_row('m000'), findsOneWidget);
      expect(find.byType(Switch), findsNothing);
      expect([events.first.$1, events.first.$2], ['checkin_timeline_view', <String, Object>{'view': 'list', 'own': false}]);
    });
  });

  group('visibility switch', () {
    testWidgets('off by default; turning it on saves at once, changes the '
        'caption and stays on when the screen opens again', (tester) async {
      usePhone(tester);
      final w = _world();
      await pump(tester, FakeCheckinRepository(world: w));
      expect(
        find.text(
          'Chỉ mình bạn xem. Các điểm bạn chụp vẫn được tính ẩn danh vào bản '
          'đồ mật độ.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(w.timelinePublic['u1'], isTrue);
      expect(
        find.text('Người khác xem được các điểm và ngày bạn đã chụp.'),
        findsOneWidget,
      );
      expect([events.last.$1, events.last.$2], ['checkin_visibility_set', <String, Object>{'public': true}]);

      await tester.pumpWidget(const SizedBox());
      await pump(tester, FakeCheckinRepository(world: w));
      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    });

    testWidgets('a failed save puts the switch back and says so', (
      tester,
    ) async {
      usePhone(tester);
      await pump(tester, _FailingSave(world: _world()));
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
      expect(find.text('Chưa lưu được. Thử lại sau.'), findsOneWidget);
      expect(
        events.where((e) => e.$1 == 'checkin_visibility_set'),
        isEmpty,
      );
    });

    testWidgets('the switch reads its label and state', (tester) async {
      usePhone(tester);
      final handle = tester.ensureSemantics();
      await pump(tester, FakeCheckinRepository(world: _world()));
      final node = tester.getSemantics(find.byType(Switch));
      expect(node.label, contains('Cho người khác xem dòng thời gian'));
      expect(node.flagsCollection.isToggled, isNot(true));
      handle.dispose();
    });
  });

  group('map', () {
    testWidgets('rebuilds hand the engine the same path, so the camera is '
        'not reframed', (tester) async {
      usePhone(tester);
      await pump(tester, FakeCheckinRepository(world: _world()));
      await tester.tap(find.text('Bản đồ'));
      await tester.pumpAndSettle();
      final first = engine.path;
      expect(first, hasLength(3));
      final builds = engine.builds;
      // Away and back: the screen rebuilds the map from the same items.
      await tester.tap(find.text('Danh sách'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bản đồ'));
      await tester.pumpAndSettle();
      expect(engine.builds, greaterThan(builds));
      expect(identical(engine.path, first), isTrue);
    });

    test('samePath compares content', () {
      const a = MapPoint(lat: 1, lng: 2);
      const b = MapPoint(lat: 3, lng: 4);
      expect(samePath([a, b], [const MapPoint(lat: 1, lng: 2), b]), isTrue);
      expect(samePath([a, b], [b, a]), isFalse);
      expect(samePath([a], [a, b]), isFalse);
      expect(samePath(const [], const []), isTrue);
    });

    testWidgets('one numbered pin per spot in order of first visit, joined '
        'old → new; a revisited spot shows its count', (tester) async {
      usePhone(tester);
      await pump(tester, FakeCheckinRepository(world: _world()));
      expect([events.single.$1, events.single.$2], ['checkin_timeline_view', <String, Object>{'view': 'list', 'own': true}]);
      await tester.tap(find.text('Bản đồ'));
      await tester.pumpAndSettle();

      expect([events.last.$1, events.last.$2], ['checkin_timeline_view', <String, Object>{'view': 'map', 'own': true}]);
      // First visits: Cầu Đất 11/2025, sông Hồng 10/2026, Mù Cang Chải 12/2026.
      expect([for (final m in engine.markers) m.id], ['s1', 's2', 's3']);
      expect(
        [for (final p in engine.path) (p.lat, p.lng)],
        [
          (_dalat.lat, _dalat.lng),
          (_songHong.lat, _songHong.lng),
          (_muCangChai.lat, _muCangChai.lng),
        ],
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('marker-s1')),
          matching: find.text('×2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('marker-s3')),
          matching: find.text('3'),
        ),
        findsOneWidget,
      );
      expect(find.text('5 lần chụp · 3 điểm'), findsOneWidget);
      expect(
        find.text('2 lần · gần nhất 12/12/2026 · Đúng mùa'),
        findsOneWidget,
      );
      expect(find.text('03/12/2026 · Buổi chụp có thợ'), findsOneWidget);
      expect(find.textContaining('Hiện 200'), findsNothing);
    });

    testWidgets('tapping a pin or a sheet row opens S29.02', (tester) async {
      usePhone(tester);
      await pump(tester, FakeCheckinRepository(world: _world()));
      await tester.tap(find.text('Bản đồ'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('marker-s2')));
      await tester.pumpAndSettle();
      expect(find.text('stub /spots/s2'), findsOneWidget);
    });

    testWidgets('takes at most the 200 newest in pages of 100 and says so', (
      tester,
    ) async {
      usePhone(tester);
      final w = _world(seed: false);
      _addMany(w, 250);
      final repo = _CountingCheckins(world: w);
      await pump(tester, repo);
      await tester.tap(find.text('Bản đồ'));
      await tester.pumpAndSettle();
      expect(repo.limits, [20, 100, 100]);
      expect(find.text('Hiện 200 lần chụp gần nhất'), findsOneWidget);
      expect(find.text('200 lần chụp · 3 điểm'), findsOneWidget);
    });
  });

  group('S03.01 section', () {
    Future<void> pumpSection(WidgetTester tester, FakeCheckinWorld w) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: ListView(
                children: const [
                  Text('above'),
                  CheckinTimelineSection(uid: 'u2'),
                ],
              ),
            ),
          ),
          GoRoute(
            path: '/u/:uid/checkins',
            builder: (_, s) => Text('stub ${s.uri}'),
          ),
        ],
      );
      await tester.pumpWidget(
        screenRouterApp(
          router: router,
          overrides: [
            checkinRepositoryProvider.overrideWithValue(
              FakeCheckinRepository(world: w),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('a public timeline shows the section, which opens S29.12', (
      tester,
    ) async {
      usePhone(tester);
      final w = _world();
      _addMany(w, 3, user: 'u2');
      w.timelinePublic['u2'] = true;
      await pumpSection(tester, w);
      expect(find.text('Dòng thời gian chụp'), findsOneWidget);
      await tester.tap(find.text('Dòng thời gian chụp'));
      await tester.pumpAndSettle();
      expect(find.text('stub /u/u2/checkins'), findsOneWidget);
    });

    testWidgets('a private timeline (not_found) has no section at all', (
      tester,
    ) async {
      usePhone(tester);
      final w = _world();
      _addMany(w, 3, user: 'u2');
      await pumpSection(tester, w);
      expect(find.text('above'), findsOneWidget);
      expect(find.text('Dòng thời gian chụp'), findsNothing);
      expect(find.byKey(const Key('checkin-timeline-section')), findsNothing);
    });
  });

  group('layout', () {
    for (final brightness in Brightness.values) {
      testWidgets('320 dp at 1.3×, $brightness: list, map and empty fit', (
        tester,
      ) async {
        usePhone(tester, width: 320, height: 640);
        await pump(
          tester,
          FakeCheckinRepository(world: _world()),
          brightness: brightness,
          textScale: 1.3,
        );
        expect(tester.takeException(), isNull);
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Bản đồ'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox());
        await pump(
          tester,
          FakeCheckinRepository(world: _world(seed: false)),
          brightness: brightness,
          textScale: 1.3,
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
