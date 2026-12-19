// test/features/viewpoints/review_screen_test.dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/internal/review_screen.dart';

import '../../support/fake_spot_repository.dart';
import '../../support/screen_host.dart';
import '../../support/viewpoints_world.dart';

Spot _spot() => const Spot(
  id: 's1',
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
  tips: [],
  seasonMonths: [],
  stats: SpotStats(
    posts14d: 0,
    events: 0,
    bookings14d: 0,
    openSchedules: 0,
    providersWeek: 0,
    providersWeekend: 0,
  ),
);

List<StaffPhoto> _photos(String id, int n, {bool ready = true}) => [
  for (var i = 0; i < n; i++)
    StaffPhoto(
      fileId: '$id-f$i',
      position: i,
      capturedAt: DateTime.utc(2026, 12, 5),
      url: ready ? 'https://img.test/$id-$i.jpg' : null,
      thumbUrl: ready ? 'https://img.test/$id-$i-t.jpg' : null,
    ),
];

StaffViewpoint _row(
  String id,
  String name, {
  required DateTime at,
  ViewpointStatus status = ViewpointStatus.submitted,
  String by = 'u-na',
  double dLat = 0,
  bool ready = true,
  int photos = 3,
  int? elevation = 1387,
  String? zone = 'z_tl',
  String? description,
  List<BestTime> times = const [BestTime.morning, BestTime.sunrise],
  double? accuracy = 6,
}) => StaffViewpoint(
  id: id,
  spotId: 's1',
  name: name,
  description: description,
  point: MapPoint(lat: 15.9979 + dLat, lng: 107.9877),
  accuracyM: accuracy,
  elevationM: elevation,
  zoneId: zone,
  bestTimes: times,
  status: status,
  source: 'app',
  createdBy: by,
  capturedAt: at,
  version: 1,
  createdAt: at,
  updatedAt: at,
  photos: _photos(id, photos, ready: ready),
);

/// 05/12/2026 09:42 in Vietnam.
final _t0 = DateTime.utc(2026, 12, 5, 2, 42);

class _Host {
  _Host({bool otherAdmins = true}) {
    world = ViewpointsWorld()..asCreator(admin: true);
    world.staff
      ..otherAdmins = otherAdmins ? 1 : 0
      ..team = const [
        StaffMember(uid: 'u-na', name: 'Ngọc Anh', role: 'creator'),
        StaffMember(uid: 'u-me', name: 'Tôi', role: 'admin'),
      ]
      ..layouts['s1'] = ViewpointsWorld.baNa().layout;
  }

  late final ViewpointsWorld world;
  final visited = <String>[];

  void seedThree() {
    world.staff
      ..seed(
        _row(
          'a',
          'Sân chùa Linh Ứng',
          at: _t0,
          description:
              'Sân trước chùa nhìn ra thung lũng, sương tan khoảng 7 giờ.',
        ),
      )
      ..seed(_row('b', 'Hồ sen', at: _t0.add(const Duration(minutes: 5))))
      ..seed(_row('c', 'Nhà ga', at: _t0.add(const Duration(minutes: 9))));
  }

  Future<void> pump(WidgetTester tester, {String? id}) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    final spots = FakeSpotRepository()..seedSpot(_spot());
    final router = GoRouter(
      initialLocation: '/internal/viewpoints/${id ?? 'a'}/review',
      routes: [
        GoRoute(
          path: '/internal/viewpoints',
          builder: (_, _) => const Text('MINE'),
          routes: [
            GoRoute(
              path: ':id/review',
              builder: (_, s) => ReviewScreen(startId: s.pathParameters['id']),
            ),
            GoRoute(
              path: ':id/edit',
              builder: (_, s) {
                visited.add(s.uri.toString());
                return const Text('EDIT');
              },
            ),
          ],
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
    await settle(tester);
  }
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _t(String t) => find.text(t);

void main() {
  testWidgets('mock parity S29.11', (tester) async {
    final h = _Host()..seedThree();
    await h.pump(tester);
    expect(_t('Duyệt chỗ đứng'), findsOneWidget);
    expect(_t('1/3'), findsOneWidget);
    expect(_t('Sân chùa Linh Ứng'), findsOneWidget);
    expect(_t('Ngọc Anh · Creator · gửi 09:42 · Bà Nà Hills'), findsOneWidget);
    expect(_t('GPS ±6 m'), findsOneWidget);
    expect(_t('© OpenStreetMap'), findsOneWidget);
    expect(_t('Trong phạm vi'), findsOneWidget);
    expect(_t('Khu: Tâm linh'), findsOneWidget);
    expect(_t('1.387 m'), findsOneWidget);
    expect(_t('3 ảnh'), findsOneWidget);
    expect(_t('Sáng · Bình minh'), findsOneWidget);
    expect(
      _t('Sân trước chùa nhìn ra thung lũng, sương tan khoảng 7 giờ.'),
      findsOneWidget,
    );
    expect(_t('Từ chối'), findsOneWidget);
    expect(_t('Duyệt'), findsOneWidget);
    expect(_t('Sửa trước khi duyệt'), findsOneWidget);
    // The only primary action.
    expect(find.byType(CtaSurface), findsOneWidget);
    expect(find.byKey(const Key('review-duplicate')), findsNothing);
  });

  testWidgets('out of range shows the red chip, no elevation says so', (
    tester,
  ) async {
    final h = _Host();
    h.world.staff.seed(
      _row('a', 'Xa', at: _t0, dLat: 0.5, elevation: null, accuracy: null),
    );
    await h.pump(tester);
    expect(_t('Ngoài phạm vi'), findsOneWidget);
    expect(_t('Chưa có độ cao'), findsOneWidget);
    expect(find.byKey(const Key('review-gps')), findsNothing);
  });

  testWidgets('oldest first', (tester) async {
    final h = _Host()..seedThree();
    // Open with no id in the route: the oldest row leads.
    await h.pump(tester, id: 'none');
    expect(_t('1/3'), findsOneWidget);
    expect(_t('Sân chùa Linh Ứng'), findsOneWidget);
  });

  testWidgets('approve sends decision approve, toasts and shows 2/3', (
    tester,
  ) async {
    final h = _Host()..seedThree();
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('review-approve')));
    await settle(tester);
    expect(h.world.staff.rows['a']!.status, ViewpointStatus.approved);
    expect(_t('Đã duyệt'), findsOneWidget);
    expect(_t('2/3'), findsOneWidget);
    expect(_t('Hồ sen'), findsOneWidget);
  });

  testWidgets('after the last item the empty state shows', (tester) async {
    final h = _Host();
    h.world.staff.seed(_row('a', 'Một mình', at: _t0));
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('review-approve')));
    await settle(tester);
    expect(_t('Không còn chỗ đứng chờ duyệt'), findsOneWidget);
    expect(find.byKey(const Key('review-approve')), findsNothing);
  });

  testWidgets('processing photos disable Duyệt with Ảnh đang xử lý', (
    tester,
  ) async {
    final h = _Host();
    h.world.staff.seed(_row('a', 'Chờ ảnh', at: _t0, ready: false));
    await h.pump(tester);
    expect(_t('Ảnh đang xử lý'), findsOneWidget);
    expect(_t('Duyệt'), findsNothing);
    final b = tester.widget<AppButton>(find.byKey(const Key('review-approve')));
    expect(b.onPressed, isNull);
  });

  testWidgets('a duplicate within 30 m shows the orange warning', (
    tester,
  ) async {
    final h = _Host()..seedThree();
    h.world.staff.seed(
      _row(
        'ok',
        'Đã duyệt gần',
        at: _t0,
        status: ViewpointStatus.approved,
        dLat: 0.0001,
      ),
    );
    await h.pump(tester);
    expect(find.byKey(const Key('review-duplicate')), findsOneWidget);
    expect(find.textContaining('Đã duyệt gần'), findsOneWidget);
  });

  testWidgets('Sửa trước khi duyệt opens the edit route with review=1', (
    tester,
  ) async {
    final h = _Host()..seedThree();
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('review-edit')));
    await settle(tester);
    expect(h.visited, ['/internal/viewpoints/a/edit?review=1']);
  });

  testWidgets(
    'own item opened by id shows Cần admin khác duyệt instead of the footer',
    (tester) async {
      final h = _Host()..seedThree();
      h.world.staff.seed(
        _row(
          'mine',
          'Của tôi',
          at: _t0.subtract(const Duration(hours: 1)),
          by: 'u-me',
        ),
      );
      await h.pump(tester, id: 'mine');
      expect(find.byKey(const Key('review-needs-other-admin')), findsOneWidget);
      expect(_t('Duyệt'), findsNothing);
      expect(_t('Từ chối'), findsNothing);
      expect(_t('Sửa trước khi duyệt'), findsNothing);
      expect(find.byType(CtaSurface), findsNothing);
      // Shown alone first, then the three others.
      expect(_t('1/4'), findsOneWidget);
      await tester.tap(find.byKey(const Key('review-next')));
      await settle(tester);
      expect(_t('2/4'), findsOneWidget);
      expect(_t('Sân chùa Linh Ứng'), findsOneWidget);
      expect(find.byKey(const Key('review-approve')), findsOneWidget);
    },
  );

  testWidgets(
    'same_person on approve shows Cần admin khác duyệt and moves on',
    (tester) async {
      final h = _Host(otherAdmins: false)..seedThree();
      h.world.staff.seed(
        _row(
          'mine',
          'Của tôi',
          at: _t0.subtract(const Duration(hours: 1)),
          by: 'u-me',
        ),
      );
      await h.pump(tester, id: 'mine');
      // Sole admin: reviewable, Duyệt shown, edit hidden.
      expect(find.byKey(const Key('review-approve')), findsOneWidget);
      expect(find.byKey(const Key('review-edit')), findsNothing);
      // A second admin appears before the decision: the server answers 409.
      h.world.staff.otherAdmins = 1;
      await tester.tap(find.byKey(const Key('review-approve')));
      await settle(tester);
      expect(_t('Cần admin khác duyệt'), findsOneWidget);
      expect(h.world.staff.rows['mine']!.status, ViewpointStatus.submitted);
      expect(_t('2/4'), findsOneWidget);
      expect(_t('Sân chùa Linh Ứng'), findsOneWidget);
    },
  );

  testWidgets('409 conflict (another admin decided) reloads and moves on', (
    tester,
  ) async {
    final h = _Host()..seedThree();
    await h.pump(tester);
    h.world.staff.failNext('review', const ApiException(409, 'conflict'));
    await tester.tap(find.byKey(const Key('review-approve')));
    await settle(tester);
    expect(_t('Admin khác đã xử lý bản này'), findsOneWidget);
    expect(_t('2/3'), findsOneWidget);
    expect(_t('Hồ sen'), findsOneWidget);
  });

  testWidgets('one staffMembers call for three items', (tester) async {
    final h = _Host()..seedThree();
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('review-approve')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('review-approve')));
    await settle(tester);
    expect(
      h.world.staff.calls.where((c) => c == 'GET /v1/staff/members'),
      hasLength(1),
    );
  });

  testWidgets('a failed load shows the error state with retry', (tester) async {
    final h = _Host()..seedThree();
    h.world.staff.failNext('list', const ApiException(500, 'internal'));
    await h.pump(tester);
    expect(_t('Thử lại'), findsWidgets);
    expect(find.byKey(const Key('review-approve')), findsNothing);
    await tester.tap(_t('Thử lại').first);
    await settle(tester);
    expect(find.byKey(const Key('review-approve')), findsOneWidget);
  });

  testWidgets('a decision answered mfa_required asks for the code again', (
    tester,
  ) async {
    final h = _Host()..seedThree();
    h.world.staff.failNext('review', const ApiException(403, 'mfa_required'));
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('review-approve')));
    await settle(tester);
    // Nothing was decided and the walk did not move.
    expect(h.world.staff.rows['a']!.status, ViewpointStatus.submitted);
    expect(_t('1/3'), findsOneWidget);
    expect(_t('Đã duyệt'), findsNothing);
  });

  test('a creator deep link is redirected to the list', () {
    expect(
      internalRedirect(
        const StaffAccess.staff(CollectorRole.creator),
        adminOnly: true,
      ),
      '/internal/viewpoints',
    );
    expect(
      internalRedirect(
        const StaffAccess.staff(CollectorRole.admin),
        adminOnly: true,
      ),
      isNull,
    );
  });
}
