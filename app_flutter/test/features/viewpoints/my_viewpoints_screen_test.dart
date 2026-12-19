// test/features/viewpoints/my_viewpoints_screen_test.dart
import 'dart:io';

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart' show DotRingLoader;
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_store.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/viewpoints/review_queue.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/internal/my_viewpoints_controller.dart';
import 'package:photobooking/features/viewpoints/internal/my_viewpoints_screen.dart';

import '../../support/fake_spot_repository.dart';
import '../../support/screen_host.dart';
import '../../support/viewpoints_world.dart';

/// 05/12/2026 10:00 in Vietnam.
final _now = DateTime.utc(2026, 12, 5, 3);

Spot _spot(String id, String name) => Spot(
  id: id,
  name: name,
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

StaffViewpoint _row(
  String id,
  String name,
  ViewpointStatus status, {
  required DateTime updatedAt,
  String by = 'u-me',
  String? clientId,
  String? rejectReason,
  DateTime? reviewedAt,
}) => StaffViewpoint(
  id: id,
  spotId: 's1',
  name: name,
  point: const MapPoint(lat: 15.9979, lng: 107.9877),
  status: status,
  source: 'app',
  createdBy: by,
  capturedAt: updatedAt,
  version: 1,
  createdAt: updatedAt,
  updatedAt: updatedAt,
  clientId: clientId,
  rejectReason: rejectReason,
  reviewedAt: reviewedAt,
);

QueueItem _item(
  String clientId,
  String name, {
  QueueStep step = QueueStep.photos,
  QueueState state = QueueState.queued,
  List<QueuedPhoto> photos = const [],
  int notReady = 0,
  QueueError? error,
  String? viewpointId,
  required DateTime at,
}) => QueueItem(
  clientId: clientId,
  ownerUid: 'u-me',
  kind: QueueKind.create,
  spotId: 's1',
  spotName: 'Bà Nà Hills',
  viewpointId: viewpointId,
  fields: ViewpointFields(
    name: name,
    point: const MapPoint(lat: 15.9979, lng: 107.9877),
    capturedAt: at,
  ),
  photos: photos,
  submit: true,
  step: step,
  state: state,
  nextAttemptAt: at,
  lastError: error,
  notReadyCount: notReady,
  createdAt: at,
  updatedAt: at,
);

QueuedPhoto _photo(int n, {bool done = false}) => QueuedPhoto(
  n: n,
  fileName: 'p$n.jpg',
  sizeBytes: 10,
  capturedAt: _now,
  fileId: done ? 'f$n' : null,
  uploaded: done,
  completed: done,
);

class _Store extends ViewpointQueueStore {
  _Store() : super(Directory.systemTemp);
  final removed = <String>[];

  @override
  Future<void> remove(String clientId) async => removed.add(clientId);
}

class _Host {
  _Host({bool admin = false, bool collector = true}) {
    world = ViewpointsWorld();
    if (collector) world.asCreator(admin: admin);
  }

  late final ViewpointsWorld world;
  final store = _Store();
  final visited = <String>[];

  Future<void> pump(
    WidgetTester tester, {
    String tab = '',
    bool realQueueStream = false,
    List<Override> extra = const [],
  }) async {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox());
    final spots = FakeSpotRepository()..seedSpot(_spot('s1', 'Bà Nà Hills'));
    final router = GoRouter(
      initialLocation: '/internal/viewpoints$tab',
      routes: [
        GoRoute(
          path: '/internal/viewpoints',
          builder: (_, s) => MyViewpointsScreen(
            reviewTab: s.uri.queryParameters['tab'] == 'review',
          ),
          routes: [
            GoRoute(
              path: ':id/edit',
              builder: (_, s) {
                visited.add(s.uri.toString());
                return const Text('EDIT');
              },
            ),
            GoRoute(
              path: ':id/review',
              builder: (_, s) {
                visited.add(s.uri.toString());
                return const Text('REVIEW');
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
          clockProvider.overrideWithValue(() => _now),
          viewpointQueueStoreProvider.overrideWithValue(store),
          ...extra,
        ],
      ),
    );
    await _settle(tester);
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 12; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Finder _t(String t) => find.text(t);

void _seedMock(ViewpointsWorld w) {
  w.queued
    ..add(
      _item(
        'c1',
        'Cầu Vàng · góc lan can phía đông',
        photos: [_photo(1, done: true), _photo(2, done: true), _photo(3)],
        at: _now,
      ),
    )
    ..add(
      _item(
        'c2',
        'Hồ sen chờ gửi',
        step: QueueStep.submit,
        at: _now.subtract(const Duration(minutes: 5)),
      ),
    );
  w.staff
    ..seed(
      _row(
        'v_draft',
        'Vườn Le Jardin, lối hoa',
        ViewpointStatus.draft,
        updatedAt: DateTime.utc(2026, 12, 4, 14),
      ),
    )
    ..seed(
      _row(
        'v_sub',
        'Sân chùa Linh Ứng',
        ViewpointStatus.submitted,
        updatedAt: DateTime.utc(2026, 12, 5, 2, 42),
      ),
    )
    ..seed(
      _row(
        'v_rej',
        'Lâu đài Mặt Trăng',
        ViewpointStatus.rejected,
        updatedAt: DateTime.utc(2026, 12, 2),
        rejectReason: 'Ảnh ngược sáng, chụp lại buổi sáng giúp mình.',
      ),
    )
    ..seed(
      _row(
        'v_ok',
        'Linh Phong Bảo Tháp',
        ViewpointStatus.approved,
        updatedAt: DateTime.utc(2026, 11, 28, 5),
        reviewedAt: DateTime.utc(2026, 11, 28, 5),
      ),
    );
}

void main() {
  testWidgets('mock parity S29.10', (tester) async {
    final h = _Host(admin: true);
    _seedMock(h.world);
    // Four waiting rows: three of others, one the admin's own (not counted).
    for (var i = 1; i <= 3; i++) {
      h.world.staff.seed(
        _row(
          'o$i',
          'Chờ $i',
          ViewpointStatus.submitted,
          updatedAt: DateTime.utc(2026, 12, 1, i),
          by: 'u-other',
        ),
      );
    }
    await h.pump(tester);
    expect(_t('Chỗ đứng chụp'), findsOneWidget);
    expect(_t('Nội bộ'), findsOneWidget);
    expect(_t('Của tôi'), findsOneWidget);
    expect(_t('Chờ duyệt · 3'), findsOneWidget);
    expect(_t('2 chỗ đứng chờ mạng'), findsOneWidget);
    expect(_t('Giữ app mở để gửi; ảnh đã nằm trên máy.'), findsOneWidget);
    expect(_t('Gửi lại'), findsOneWidget);
    expect(_t('Cầu Vàng · góc lan can phía đông'), findsOneWidget);
    expect(_t('Bà Nà Hills · ảnh 2/3 đã tải'), findsOneWidget);
    expect(_t('Chờ mạng'), findsNWidgets(2));
    expect(_t('Bà Nà Hills · đang gửi'), findsOneWidget);
    expect(_t('Vườn Le Jardin, lối hoa'), findsOneWidget);
    expect(_t('Bà Nà Hills · hôm qua'), findsOneWidget);
    expect(_t('Nháp'), findsOneWidget);
    expect(_t('Sân chùa Linh Ứng'), findsOneWidget);
    expect(_t('Bà Nà Hills · gửi 09:42'), findsOneWidget);
    expect(_t('Lâu đài Mặt Trăng'), findsOneWidget);
    expect(
      _t('“Ảnh ngược sáng, chụp lại buổi sáng giúp mình.”'),
      findsOneWidget,
    );
    expect(_t('Sửa và gửi lại'), findsOneWidget);
    expect(_t('Bị từ chối'), findsOneWidget);
    expect(_t('Linh Phong Bảo Tháp'), findsOneWidget);
    expect(_t('Bà Nà Hills · duyệt 28/11'), findsOneWidget);
    expect(_t('Đã duyệt'), findsOneWidget);
    // The admin's own waiting row is listed once, in the mine list.
    expect(_t('Chờ duyệt'), findsOneWidget);
  });

  testWidgets('creator has no Chờ duyệt tab', (tester) async {
    final h = _Host();
    _seedMock(h.world);
    await h.pump(tester);
    expect(_t('Của tôi'), findsNothing);
    expect(find.textContaining('Chờ duyệt ·'), findsNothing);
    expect(_t('Vườn Le Jardin, lối hoa'), findsOneWidget);
  });

  testWidgets('Chờ duyệt tab opens the oldest waiting row', (tester) async {
    final h = _Host(admin: true);
    for (var i = 1; i <= 2; i++) {
      h.world.staff.seed(
        _row(
          'o$i',
          'Chờ $i',
          ViewpointStatus.submitted,
          updatedAt: DateTime.utc(2026, 12, 1, i),
          by: 'u-other',
        ),
      );
    }
    await h.pump(tester);
    await tester.tap(_t('Chờ duyệt · 2'));
    await _settle(tester);
    expect(h.visited, ['/internal/viewpoints/o1/review']);
  });

  testWidgets('Gửi lại pokes the engine', (tester) async {
    final h = _Host();
    _seedMock(h.world);
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('my-vp-retry')));
    await tester.pump();
    expect(h.world.engine.calls, contains('poke'));
  });

  testWidgets('a server row whose clientId is queued is shown once', (
    tester,
  ) async {
    final h = _Host();
    h.world.queued.add(
      _item('c9', 'Góc trùng', step: QueueStep.submit, at: _now),
    );
    h.world.staff.seed(
      _row(
        'v9',
        'Góc trùng',
        ViewpointStatus.draft,
        updatedAt: _now,
        clientId: 'c9',
      ),
    );
    await h.pump(tester);
    expect(_t('Góc trùng'), findsOneWidget);
    expect(_t('Chờ mạng'), findsOneWidget);
    expect(_t('Nháp'), findsNothing);
  });

  testWidgets('Sửa và gửi lại opens the edit route', (tester) async {
    final h = _Host();
    _seedMock(h.world);
    await h.pump(tester);
    await tester.tap(_t('Sửa và gửi lại'));
    await _settle(tester);
    expect(h.visited, ['/internal/viewpoints/v_rej/edit?spot=s1']);
  });

  testWidgets('a queued row opens the capture screen by its clientId', (
    tester,
  ) async {
    final h = _Host();
    _seedMock(h.world);
    await h.pump(tester);
    await tester.tap(_t('Cầu Vàng · góc lan can phía đông'));
    await _settle(tester);
    expect(h.visited, ['/internal/viewpoints/c1/edit?spot=s1']);
  });

  testWidgets('an approved row is not editable for a creator', (tester) async {
    final h = _Host();
    _seedMock(h.world);
    await h.pump(tester);
    await tester.tap(_t('Linh Phong Bảo Tháp'));
    await _settle(tester);
    expect(h.visited, isEmpty);
  });

  testWidgets('paging loads the next 20 on scroll', (tester) async {
    final h = _Host();
    for (var i = 0; i < 45; i++) {
      h.world.staff.seed(
        _row(
          'p$i',
          'Chỗ $i',
          ViewpointStatus.draft,
          updatedAt: DateTime.utc(2026, 11, 1).add(Duration(minutes: i)),
        ),
      );
    }
    await h.pump(tester);
    int pages() => h.world.staff.calls
        .where((c) => c == 'GET /v1/staff/viewpoints')
        .length;
    expect(pages(), 1);
    for (var i = 0; i < 6 && pages() < 3; i++) {
      await tester.drag(
        find.byKey(const Key('my-vp-list')),
        const Offset(0, -4000),
      );
      await _settle(tester);
    }
    expect(pages(), 3);
    expect(find.text("Chỗ 0", skipOffstage: false), findsOneWidget);
  });

  testWidgets('waiting on not_ready shows Đang chờ xử lý ảnh', (tester) async {
    final h = _Host();
    h.world.queued.add(
      _item('c1', 'Chờ ảnh', step: QueueStep.submit, notReady: 2, at: _now),
    );
    await h.pump(tester);
    expect(_t('Bà Nà Hills · Đang chờ xử lý ảnh'), findsOneWidget);
  });

  testWidgets('a needs-fix row shows the error and Sửa', (tester) async {
    final h = _Host();
    h.world.queued.add(
      _item(
        'c1',
        'Tên sai',
        state: QueueState.needsFix,
        error: const QueueError('validation_failed', field: 'name'),
        at: _now,
      ),
    );
    await h.pump(tester);
    expect(_t('Tên từ 2 đến 80 ký tự.'), findsOneWidget);
    expect(_t('Sửa'), findsOneWidget);
    // Not counted as waiting for the network.
    expect(find.textContaining('chờ mạng'), findsNothing);
  });

  testWidgets('paused mfa shows Cần xác thực hai bước and tapping runs the '
      'step-up', (tester) async {
    final h = _Host();
    h.world.queued.add(
      _item('c1', 'Chờ mã', state: QueueState.pausedMfa, at: _now),
    );
    h.world.auth.totpCode = '123456';
    await h.pump(tester);
    expect(_t('Cần xác thực hai bước'), findsOneWidget);
    await tester.tap(find.byKey(const Key('my-vp-banner')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('reauth-go')));
    await _settle(tester);
    await tester.enterText(find.byKey(const Key('totp-code')), '123456');
    await _settle(tester);
    expect(h.world.engine.calls, contains('resume u-me'));
  });

  testWidgets('paused forbidden says the account may no longer send', (
    tester,
  ) async {
    final h = _Host();
    h.world.queued.add(
      _item('c1', 'Mất quyền', state: QueueState.pausedForbidden, at: _now),
    );
    await h.pump(tester);
    expect(_t('Tài khoản không còn quyền gửi'), findsOneWidget);
  });

  testWidgets('local-only mode after revocation lists queue rows and calls no '
      'staff path', (tester) async {
    final h = _Host(collector: false);
    h.world.queued.add(
      _item('c1', 'Còn trên máy', state: QueueState.pausedForbidden, at: _now),
    );
    await h.pump(tester);
    expect(_t('Còn trên máy'), findsOneWidget);
    expect(_t('Tài khoản không còn quyền gửi'), findsOneWidget);
    expect(h.world.staff.calls.where((c) => c.contains('/v1/staff/')), isEmpty);
  });

  testWidgets('Xoá khỏi máy asks first and removes the folder', (tester) async {
    final h = _Host();
    h.world.queued.add(
      _item(
        'c1',
        'Bỏ đi',
        photos: [_photo(1, done: true), _photo(2)],
        at: _now,
      ),
    );
    await h.pump(tester);
    await tester.tap(find.byKey(const Key('my-vp-menu-c1')));
    await _settle(tester);
    await tester.tap(find.byKey(const Key('my-vp-delete-c1')));
    await _settle(tester);
    expect(_t('Bản này chưa được gửi. Xoá khỏi máy?'), findsOneWidget);
    // Nothing is removed before the confirmation.
    expect(h.store.removed, isEmpty);
    await tester.tap(find.widgetWithText(FilledButton, 'Xoá khỏi máy').last);
    await _settle(tester);
    expect(h.store.removed, ['c1']);
    // The photo that reached the server is dropped there too.
    expect(h.world.staff.calls, contains('DELETE /v1/files/f1'));
  });

  testWidgets(
    'Xoá khỏi máy keeps the photos of a draft already on the server',
    (tester) async {
      final h = _Host();
      h.world.queued.add(
        _item(
          'c1',
          'Đã có bản nháp',
          step: QueueStep.submit,
          viewpointId: 'vp-9',
          photos: [_photo(1, done: true)],
          at: _now,
        ),
      );
      await h.pump(tester);
      await tester.tap(find.byKey(const Key('my-vp-menu-c1')));
      await _settle(tester);
      await tester.tap(find.byKey(const Key('my-vp-delete-c1')));
      await _settle(tester);
      expect(_t('Bản này chưa được gửi. Xoá khỏi máy?'), findsNothing);
      expect(
        _t('Bản nháp đã có trên máy chủ và vẫn còn ở đó. Xoá khỏi máy?'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Xoá khỏi máy').last);
      await _settle(tester);
      expect(h.store.removed, ['c1']);
      expect(h.world.staff.calls.where((c) => c.startsWith('DELETE')), isEmpty);
    },
  );

  testWidgets('?tab=review lists the waiting rows and marks own rows', (
    tester,
  ) async {
    final h = _Host(admin: true);
    h.world.staff
      ..seed(
        _row(
          'o1',
          'Của người khác',
          ViewpointStatus.submitted,
          updatedAt: DateTime.utc(2026, 12, 1),
          by: 'u-other',
        ),
      )
      ..seed(
        _row(
          'm1',
          'Của mình',
          ViewpointStatus.submitted,
          updatedAt: DateTime.utc(2026, 12, 2),
        ),
      );
    await h.pump(tester, tab: '?tab=review');
    expect(_t('Của người khác'), findsOneWidget);
    expect(_t('Của bạn, cần admin khác duyệt'), findsOneWidget);
    await tester.tap(_t('Của người khác'));
    await _settle(tester);
    expect(h.visited, ['/internal/viewpoints/o1/review']);
  });

  testWidgets('the review tab shows an error with retry, then the rows', (
    tester,
  ) async {
    final h = _Host(admin: true);
    var calls = 0;
    await h.pump(
      tester,
      tab: '?tab=review',
      extra: [
        reviewQueueProvider.overrideWith((ref) async {
          calls++;
          if (calls == 1) throw const ApiException(500, 'internal');
          return ReviewQueue(
            reviewable: [
              _row(
                'w1',
                'Chờ một',
                ViewpointStatus.submitted,
                updatedAt: _now,
                by: 'u-o',
              ),
            ],
            ownBlocked: const [],
          );
        }),
      ],
    );
    expect(_t('Thử lại'), findsWidgets);
    expect(find.byType(DotRingLoader), findsNothing);
    await tester.tap(_t('Thử lại').first);
    await _settle(tester);
    expect(_t('Chờ một'), findsOneWidget);
  });
}
