import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/money/money_providers.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';
import 'package:photobooking/features/booking/steps/review_step.dart';
import 'package:photobooking/features/money/normalisation_screen.dart';

import '../../support/booking_world.dart';
import '../../support/calendar_finders.dart';
import '../../support/fake_booking_repository.dart';
import '../../support/fake_normalisation_repository.dart';

Future<void> _tapButton(WidgetTester tester, String label) async {
  final button = find.widgetWithText(AppButton, label);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
}

void main() {
  testWidgets('creating the 4th order without the phone opens the checklist', (
    tester,
  ) async {
    final day12 = DateTime.utc(2026, 10, 12);
    final repo = FakeBookingRepository();
    final normalisation = FakeNormalisationRepository(
      status: FakeNormalisationRepository.freeOrders(0),
    );
    final handles = await pumpBookingRoute(
      tester,
      path: '/u/p1/book',
      bookings: repo,
      days: {day12: AvailabilityDay(day: day12, state: DayState.free)},
      signedInUid: 'c1',
      extraRoutes: [
        GoRoute(
          path: normalisationPath,
          builder: (_, _) => const NormalisationScreen(),
        ),
      ],
      extraOverrides: [
        normalisationRepositoryProvider.overrideWithValue(normalisation),
      ],
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Gói Chân Dung'));
    await tester.pumpAndSettle();
    await _tapButton(tester, 'Tiếp tục · 1.500.000₫');
    await tester.pumpAndSettle();
    await tester.tap(dayByLabel('12 tháng 10, rảnh'));
    await tester.pumpAndSettle();
    final slot = find.widgetWithText(AppChip, '15:30');
    await tester.ensureVisible(slot);
    await tester.tap(slot);
    await tester.pumpAndSettle();
    await _tapButton(tester, 'Tiếp tục · 1.500.000₫');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bến Bạch Đằng');
    await tester.pumpAndSettle();
    await _tapButton(tester, 'Tiếp tục · 1.500.000₫');
    await tester.pumpAndSettle();
    expect(find.byType(ReviewStep), findsOneWidget);

    // The server refuses the new order: free orders used up, data not
    // standardised.
    repo.nextError = BookingErrorCode.normalisationRequired;
    await _tapButton(tester, 'Thanh toán 1.500.000₫');
    await tester.pumpAndSettle();

    expect(handles.location, normalisationPath);
    expect(find.text('Chuẩn hoá dữ liệu'), findsWidgets);
    expect(find.textContaining('đã dùng hết đơn miễn phí'), findsOneWidget);
  });
}
