// test/features/viewpoints/reject_sheet_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/internal/reject_sheet.dart';
import 'package:photobooking/features/viewpoints/internal/review_screen.dart';

import '../../support/fake_spot_repository.dart';
import '../../support/screen_host.dart';
import '../../support/viewpoints_world.dart';
import 'review_screen_test.dart' show settle;

const _mockReason = 'Ảnh ngược sáng, chụp lại buổi sáng giúp mình.';

Future<void> _open(WidgetTester tester, List<String?> out) async {
  tester.view.physicalSize = const Size(390, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    screenApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () async => out.add(
                await showRejectSheet(
                  context,
                  viewpointName: 'Sân chùa Linh Ứng',
                  senderName: 'Ngọc Anh',
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await settle(tester);
}

Finder get _field => find.byKey(const Key('reject-reason'));

Finder get _confirm => find.widgetWithText(AppButton, 'Từ chối');

bool _enabled(WidgetTester tester) =>
    tester.widget<AppButton>(_confirm).onPressed != null;

void main() {
  testWidgets('mock parity S29.11-reject', (tester) async {
    await _open(tester, []);
    expect(find.text('Từ chối "Sân chùa Linh Ứng"?'), findsOneWidget);
    expect(
      find.text('Ngọc Anh sẽ thấy lý do và có thể sửa rồi gửi lại.'),
      findsOneWidget,
    );
    for (final c in [
      'Ảnh mờ hoặc ngược sáng',
      'Sai vị trí',
      'Trùng chỗ đã có',
      'Lộ mặt người lạ',
      'Thiếu mô tả',
    ]) {
      expect(find.text(c), findsOneWidget, reason: c);
    }
    expect(find.text('Lý do · 5–300 ký tự'), findsOneWidget);
    expect(find.text('0/300'), findsOneWidget);
    await tester.enterText(_field, _mockReason);
    await tester.pump();
    expect(find.text('45/300'), findsOneWidget);
    expect(find.text('Huỷ'), findsOneWidget);
  });

  testWidgets('a chip fills the field and stays editable', (tester) async {
    await _open(tester, []);
    await tester.tap(find.text('Sai vị trí'));
    await tester.pump();
    expect(tester.widget<TextField>(_field).controller!.text, 'Sai vị trí');
    await tester.enterText(_field, 'Sai vị trí, lệch 20 m');
    await tester.pump();
    expect(find.text('21/300'), findsOneWidget);
  });

  testWidgets('4 characters keep Từ chối disabled, 5 enable it', (
    tester,
  ) async {
    await _open(tester, []);
    expect(_enabled(tester), isFalse);
    await tester.enterText(_field, 'abcd');
    await tester.pump();
    expect(_enabled(tester), isFalse);
    await tester.enterText(_field, '  abcd  ');
    await tester.pump();
    expect(_enabled(tester), isFalse);
    await tester.enterText(_field, 'abcde');
    await tester.pump();
    expect(_enabled(tester), isTrue);
  });

  testWidgets('301 characters cannot be typed past 300', (tester) async {
    await _open(tester, []);
    await tester.enterText(_field, 'a' * 301);
    await tester.pump();
    expect(tester.widget<TextField>(_field).controller!.text.length, 300);
    expect(find.text('300/300'), findsOneWidget);
  });

  testWidgets('Từ chối is red, not the gradient button', (tester) async {
    await _open(tester, []);
    expect(find.byType(CtaSurface), findsNothing);
    expect(_confirm, findsOneWidget);
  });

  testWidgets('returns the trimmed reason', (tester) async {
    final out = <String?>[];
    await _open(tester, out);
    await tester.enterText(_field, '  Sai vị trí hẳn  ');
    await tester.pump();
    await tester.tap(_confirm);
    await settle(tester);
    expect(out, ['Sai vị trí hẳn']);
  });

  testWidgets('Huỷ returns null', (tester) async {
    final out = <String?>[];
    await _open(tester, out);
    await tester.enterText(_field, 'Sai vị trí hẳn');
    await tester.pump();
    await tester.tap(find.text('Huỷ'));
    await settle(tester);
    expect(out, [null]);
  });

  testWidgets('in the screen: reject sends the reason, toasts and moves on', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final world = ViewpointsWorld()..asCreator(admin: true);
    final t0 = DateTime.utc(2026, 12, 5, 2, 42);
    StaffViewpoint row(String id, String name, DateTime at) => StaffViewpoint(
      id: id,
      spotId: 's1',
      name: name,
      point: const MapPoint(lat: 15.9979, lng: 107.9877),
      status: ViewpointStatus.submitted,
      source: 'app',
      createdBy: 'u-na',
      capturedAt: at,
      version: 1,
      createdAt: at,
      updatedAt: at,
      photos: [
        StaffPhoto(
          fileId: '$id-f',
          position: 0,
          capturedAt: at,
          url: 'https://img.test/$id.jpg',
        ),
      ],
    );
    world.staff
      ..team = const [
        StaffMember(uid: 'u-na', name: 'Ngọc Anh', role: 'creator'),
      ]
      ..layouts['s1'] = ViewpointsWorld.baNa().layout
      ..seed(row('a', 'Sân chùa Linh Ứng', t0))
      ..seed(row('b', 'Hồ sen', t0.add(const Duration(minutes: 5))));
    await tester.pumpWidget(const SizedBox());
    final router = GoRouter(
      initialLocation: '/review',
      routes: [
        GoRoute(
          path: '/review',
          builder: (_, _) => const ReviewScreen(startId: 'a'),
        ),
      ],
    );
    await tester.pumpWidget(
      screenRouterApp(
        router: router,
        overrides: [
          ...world.overrides,
          spotRepositoryProvider.overrideWithValue(
            FakeSpotRepository()..seedSpot(_spotFor()),
          ),
        ],
      ),
    );
    await settle(tester);
    await tester.tap(find.byKey(const Key('review-reject')));
    await settle(tester);
    expect(find.text('Từ chối "Sân chùa Linh Ứng"?'), findsOneWidget);
    await tester.enterText(_field, _mockReason);
    await tester.pump();
    await tester.tap(_confirm.last);
    await settle(tester);
    final r = world.staff.rows['a']!;
    expect(r.status, ViewpointStatus.rejected);
    expect(r.rejectReason, _mockReason);
    expect(find.text('Đã từ chối'), findsOneWidget);
    expect(find.text('2/2'), findsOneWidget);
    expect(find.text('Hồ sen'), findsOneWidget);
  });
}

Spot _spotFor() => const Spot(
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
