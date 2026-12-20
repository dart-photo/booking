import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking_repository.dart';

void main() {

  group('createBooking add-on payload', () {
  });

  test(
    'bookingErrorOf maps addon_changed, addon_not_applicable, pickup_required',
    () {
      expect(
        bookingErrorOf(const BookingException('addon_changed')),
        BookingErrorCode.addonChanged,
      );
      expect(
        bookingErrorOf(const BookingException('addon_not_applicable')),
        BookingErrorCode.addonNotApplicable,
      );
      expect(
        bookingErrorOf(const BookingException('pickup_required')),
        BookingErrorCode.pickupRequired,
      );
    },
  );
}
