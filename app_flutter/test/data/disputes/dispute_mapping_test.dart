import 'package:flutter_test/flutter_test.dart';

import 'package:photobooking/data/disputes/dispute.dart';

void main() {
  group('Dispute mapping', () {

    test('disputeCode takes the last 4 characters upper-cased', () {
      expect(disputeCode('01jdisputeaaaaaaaaaaaak7q2'), 'K7Q2');
      expect(disputeCode('ab'), 'AB');
    });

    test(
      'DisputeReason.offeredFor(deliveryCheck) is photos_missing, not_as_sample, link_broken, other',
      () {
        String codes(DisputeOrigin o) =>
            DisputeReason.offeredFor(o).map((r) => r.code).join(',');
        expect(
          codes(DisputeOrigin.deliveryCheck),
          'photos_missing,not_as_sample,link_broken,other',
        );
        expect(
          codes(DisputeOrigin.booking),
          'no_show,not_as_agreed,photos_missing,not_as_sample,link_broken,other',
        );
        expect(
          codes(DisputeOrigin.ticket),
          'event_not_held,not_as_described,other',
        );
        expect(DisputeReason.fromCode(null), DisputeReason.other);
        expect(DisputeReason.fromCode('link_broken'), DisputeReason.linkBroken);
      },
    );
  });

  group('FirestoreDisputeRepository', () {
  });
}
