import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/delivery/delivery_repository.dart';

void main() {
  group('Delivery mapping', () {

    test('deliveryErrorOf maps errors correctly', () {
      expect(
        deliveryErrorOf(const DeliveryException('not_ready')),
        DeliveryErrorCode.notReady,
      );
      expect(
        deliveryErrorOf(const DeliveryException('not_eligible')),
        DeliveryErrorCode.notEligible,
      );
      expect(
        deliveryErrorOf(const DeliveryException('conflict')),
        DeliveryErrorCode.conflict,
      );
      expect(
        deliveryErrorOf(const DeliveryException('permission_denied')),
        DeliveryErrorCode.permissionDenied,
      );
      expect(
        deliveryErrorOf(const DeliveryException('unavailable')),
        DeliveryErrorCode.network,
      );
      expect(
        deliveryErrorOf(const DeliveryException('unknown_code')),
        DeliveryErrorCode.unknown,
      );
    });
  });
}
