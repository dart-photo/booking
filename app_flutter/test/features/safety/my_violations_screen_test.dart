import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/violations/violation.dart';
import 'package:photobooking/data/violations/violations_providers.dart';
import 'package:photobooking/data/violations/violations_repository.dart';
import 'package:photobooking/features/safety/my_violations_screen.dart';

import '../../support/screen_host.dart';

// 17:00 Vietnam time on 20/12/2026.
final _now = DateTime.utc(2026, 12, 20, 10);

ContactViolation _v(
  String id, {
  int level = 1,
  String kind = 'phone',
  String evidence = '09•• ••• 678',
  ViolationSource source = ViolationSource.image,
  ViolationStatus status = ViolationStatus.active,
  AppealStatus appeal = AppealStatus.none,
  DateTime? createdAt,
  DateTime? deadline,
}) {
  final at = createdAt ?? DateTime.utc(2026, 12, 18, 5);
  return ContactViolation(
    id: id,
    createdAt: at,
    source: source,
    kind: kind,
    evidence: evidence,
    level: level,
    status: status,
    appealStatus: appeal,
    appealDeadline: deadline ?? at.add(const Duration(days: 14)),
  );
}

Widget _host(FakeViolationsRepository repo, {double textScale = 1}) =>
    screenApp(
      home: const MyViolationsScreen(),
      textScale: textScale,
      overrides: [
        violationsRepositoryProvider.overrideWithValue(repo),
        clockProvider.overrideWithValue(() => _now),
      ],
    );

void main() {
  testWidgets('renders levels, voided and appeal states with masked evidence', (
    tester,
  ) async {
    final repo = FakeViolationsRepository(
      MyViolations(
        penalties: ViolationPenalties(
          uploadSuspendedUntil: DateTime.utc(2026, 12, 20, 13, 31),
        ),
        items: [
          _v('a', level: 3, appeal: AppealStatus.pending),
          _v('b', level: 2, kind: 'zalo', evidence: 'zalo: m•••'),
          _v('c', level: 1, kind: 'qr', createdAt: DateTime.utc(2026, 10, 12)),
          _v(
            'd',
            level: 1,
            kind: 'link',
            status: ViolationStatus.voided,
            appeal: AppealStatus.voided,
          ),
        ],
      ),
    );
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();

    expect(find.text('Vi phạm của tôi'), findsOneWidget);
    expect(
      find.text('Bạn tạm không tải được ảnh tới 20:31 hôm nay'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('violations-orders-banner')), findsNothing);
    expect(
      find.textContaining('lần tới sẽ tạm dừng nhận đơn 7 ngày'),
      findsOneWidget,
    );
    expect(find.textContaining('09•• ••• 678'), findsWidgets);
    expect(
      find.text('18/12 · "zalo: m•••" · khiếu nại tới 01/01'),
      findsOneWidget,
    );
    expect(find.textContaining('zalo: m•••'), findsOneWidget);
    // Status pills: pending appeal, level label, voided.
    expect(find.text('Đang xem khiếu nại'), findsOneWidget);
    expect(find.text('Cảnh cáo'), findsOneWidget);
    expect(find.text('Nhắc nhở'), findsOneWidget);
    expect(find.text('Đã huỷ'), findsOneWidget);
    // Appealable: only "b" (active, never appealed, inside 14 days); "c" is
    // past its deadline, "a" is pending, "d" is voided.
    expect(find.byKey(const Key('violation-appeal-b')), findsOneWidget);
    expect(find.byKey(const Key('violation-appeal-a')), findsNothing);
    expect(find.byKey(const Key('violation-appeal-c')), findsNothing);
    expect(find.byKey(const Key('violation-appeal-d')), findsNothing);
    expect(find.textContaining('hết hạn khiếu nại'), findsOneWidget);
  });

  testWidgets('shows the orders-paused banner for a provider', (tester) async {
    final repo = FakeViolationsRepository(
      MyViolations(
        penalties: ViolationPenalties(
          ordersPausedUntil: DateTime.utc(2026, 12, 27, 10),
        ),
        items: [_v('a', level: 4)],
      ),
    );
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    expect(find.text('Bạn tạm không nhận đơn mới tới 27/12'), findsOneWidget);
    expect(find.text('Booking đã nhận vẫn chạy.'), findsOneWidget);
    expect(find.text('Tạm dừng nhận đơn'), findsOneWidget);
  });

  testWidgets('an expired penalty shows no banner', (tester) async {
    final repo = FakeViolationsRepository(
      MyViolations(
        penalties: ViolationPenalties(
          uploadSuspendedUntil: DateTime.utc(2026, 12, 19),
        ),
        items: [_v('a')],
      ),
    );
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('violations-upload-banner')), findsNothing);
  });

  testWidgets('an appeal past 14 days cannot be sent', (tester) async {
    final repo = FakeViolationsRepository(
      MyViolations(
        items: [
          _v(
            'late',
            level: 2,
            createdAt: DateTime.utc(2026, 11, 30),
            deadline: DateTime.utc(2026, 12, 14),
          ),
        ],
      ),
    );
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('violation-appeal-late')), findsNothing);
    expect(find.text('Ảnh không có thông tin liên hệ?'), findsNothing);
    expect(repo.appeals, isEmpty);
  });

  testWidgets('appeal sheet: note counter, send once, row becomes pending', (
    tester,
  ) async {
    final repo = FakeViolationsRepository(
      MyViolations(items: [_v('b', level: 2, kind: 'zalo')]),
    );
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('violation-appeal-b')));
    await tester.pumpAndSettle();
    expect(find.text('Khiếu nại vi phạm 18/12'), findsOneWidget);
    expect(find.text('Mỗi vi phạm chỉ khiếu nại một lần.'), findsOneWidget);
    expect(find.text('0 / 300'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('appeal-note')), 'Tên quán');
    await tester.pump();
    expect(find.text('8 / 300'), findsOneWidget);
    // The field never takes more than 300 characters.
    await tester.enterText(find.byKey(const Key('appeal-note')), 'x' * 400);
    await tester.pump();
    expect(find.text('300 / 300'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('appeal-note')), 'Tên quán');

    await tester.tap(find.byKey(const Key('appeal-send')));
    await tester.pumpAndSettle();

    expect(repo.appeals, [('b', 'Tên quán')]);
    expect(
      find.text('Đã gửi khiếu nại. Bạn sẽ nhận kết quả trong 24 giờ.'),
      findsOneWidget,
    );
    expect(find.text('Đang xem khiếu nại'), findsOneWidget);
    expect(find.byKey(const Key('violation-appeal-b')), findsNothing);
  });

  testWidgets('a refused appeal keeps the sheet and says why', (tester) async {
    final repo = FakeViolationsRepository(MyViolations(items: [_v('b')]))
      ..appealFailure = AppealFailure.alreadyAppealed;
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('violation-appeal-b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('appeal-send')));
    await tester.pumpAndSettle();
    expect(find.text('Vi phạm này đã được khiếu nại.'), findsOneWidget);
    expect(find.byKey(const Key('appeal-send')), findsOneWidget);
  });

  testWidgets('refreshes when the repository emits a change (realtime)', (
    tester,
  ) async {
    final repo = FakeViolationsRepository(MyViolations(items: [_v('a')]));
    await tester.pumpWidget(_host(repo));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('violation-z')), findsNothing);
    repo.value = MyViolations(items: [_v('z', level: 2), _v('a')]);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('violation-z')), findsOneWidget);
  });

  testWidgets('empty list shows the empty state', (tester) async {
    await tester.pumpWidget(_host(FakeViolationsRepository()));
    await tester.pumpAndSettle();
    expect(find.text('Bạn chưa có vi phạm nào'), findsOneWidget);
  });

  for (final (w, scale) in [(320.0, 1.0), (320.0, 1.3)]) {
    testWidgets('fits ${w.toInt()} dp at $scale x without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = Size(w, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = FakeViolationsRepository(
        MyViolations(
          penalties: ViolationPenalties(
            uploadSuspendedUntil: DateTime.utc(2026, 12, 20, 13, 31),
            ordersPausedUntil: DateTime.utc(2026, 12, 27, 10),
          ),
          items: [
            _v('a', level: 3, appeal: AppealStatus.pending),
            _v('b', level: 2, kind: 'social', evidence: 'instagram: min•••'),
            _v('c', level: 4, kind: 'qr'),
          ],
        ),
      );
      await tester.pumpWidget(_host(repo, textScale: scale));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('violation-appeal-b')),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('violation-appeal-b')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
