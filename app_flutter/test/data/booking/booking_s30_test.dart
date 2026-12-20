import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/booking/contact_access.dart';
import 'package:photobooking/l10n/app_localizations_vi.dart';

void main() {

  group('the app `upcoming` sites (Task 4 list)', () {
    final l = AppLocalizationsVi();

    test('color, text color and label', () {
      expect(BookingStatus.shooting.color, AppColors.bookingOpened);
      expect(BookingStatus.shooting.onColor, AppColors.foreground);
      expect(BookingStatus.shooting.label(l), 'Đang chụp');
    });

    test('contact stays unlocked while shooting', () {
      expect(
        contactAccessForBooking(BookingStatus.shooting, now: DateTime.now()),
        ContactAccess.unlocked,
      );
    });
  });

  group('FirestoreBookingRepository S30 calls', () {

    test('S30 refusal codes map to booking errors', () {
      expect(
        bookingErrorOf(const BookingException('day_closed')),
        BookingErrorCode.dayClosed,
      );
      expect(
        bookingErrorOf(const BookingException('sold_out_day')),
        BookingErrorCode.soldOutDay,
      );
    });
  });
}
