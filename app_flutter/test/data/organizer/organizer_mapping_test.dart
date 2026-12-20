import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/organizer/organizer.dart';

void main() {

  group('Resident', () {

    test('waiverFor: nothing after validUntil (the domain predicate)', () {
      const r = Resident(
        providerId: 'p1',
        waivesProvider: true,
        waivesGuests: true,
        maxGuests: 2,
        validUntil: '2026-10-31',
      );
      expect(r.waiverFor('2026-10-31'), (
        provider: true,
        guests: true,
        maxGuests: 2,
      ));
      expect(r.waiverFor('2026-11-01'), (
        provider: false,
        guests: false,
        maxGuests: null,
      ));
    });
  });

  group('EntryEvent and EntryDay', () {

    test('EntryItem payload', () {
      expect(const EntryItem(ticketTypeId: 't1', qty: 2).toCallable(), {
        'ticketTypeId': 't1',
        'qty': 2,
      });
    });
  });

  group('Spot (#194) gains managedBy, access and openHours', () {
  });
}
