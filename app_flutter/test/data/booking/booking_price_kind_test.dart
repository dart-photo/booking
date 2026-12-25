import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking.dart';

void main() {
  group('BookingServiceSnapshot priceKind and ruleName', () {

    test('json keeps the fields; base is the default', () {
      final json = {
        'name': 'Gói',
        'price': 2500000,
        'durationMinutes': 60,
        'priceKind': 'rule',
        'ruleName': 'Cuối tuần',
      };
      final s = BookingServiceSnapshot.fromJson(json);

      expect(s.priceKind, PriceKind.rule);
      expect(s.toJson()['priceKind'], 'rule');
      expect(s.toJson()['ruleName'], 'Cuối tuần');
      expect(
        const BookingServiceSnapshot(
          name: 'Gói',
          price: 1,
          durationMinutes: 60,
        ).priceKind,
        PriceKind.base,
      );
    });
  });
}
