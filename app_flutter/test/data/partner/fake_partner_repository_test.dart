// test/data/partner/fake_partner_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/partner/fake_partner_repository.dart';
import 'package:photobooking/data/partner/partner_repository.dart';

import '../contracts/partner_contract.dart';

void main() {
  partnerRepositoryContract('Fake', () async {
    final store = FakePartnerStore();
    return PartnerHarness(
      as: (uid) => FakePartnerRepository(uid: uid, store: store),
      photographerId: 'photo_1',
      partnerId: 'partner_1',
      bookingWithPartnerLine: () async {
        final now = DateTime.utc(2026, 12, 11);
        return Booking(
          id: 'b1',
          customerId: 'cust_1',
          photographerId: 'photo_1',
          serviceId: 'svc_1',
          serviceSnapshot: const BookingServiceSnapshot(
            name: 'Gói ngoại cảnh',
            price: 1500000,
            durationMinutes: 120,
          ),
          day: '2026-12-20',
          start: '09:00',
          end: '11:00',
          place: const BookingPlace(name: 'Hồ Tây'),
          addons: const [
            BookingAddonLine(
              addonId: 'addon_1',
              kind: AddonKind.makeup,
              name: 'Trang điểm',
              unit: AddonUnit.perPerson,
              unitPrice: 500000,
              qty: 1,
              amount: 500000,
              partnerId: 'partner_1',
              partnerName: 'Mai Makeup',
            ),
          ],
          shares: const [
            BookingPartyShare(
              partyId: 'photo_1',
              role: 'photographer',
              amountVnd: 1500000,
            ),
            BookingPartyShare(
              partyId: 'partner_1',
              role: 'partner',
              amountVnd: 500000,
            ),
          ],
          status: BookingStatus.upcoming,
          deposit: 2000000,
          remaining: 0,
          createdAt: now,
          updatedAt: now,
        );
      },
    );
  });

  group('FakePartnerRepository', () {
    test('listPhotographerPartners returns only active verified non-suspended partners', () async {
      final store = FakePartnerStore();
      final now = DateTime.utc(2026, 12, 11);
      store.profiles['p_verified'] = PartnerProfile(
        userId: 'p_verified',
        kind: PartnerKind.makeup,
        headline: 'Pro makeup',
        verified: true,
        suspended: false,
        createdAt: now,
        updatedAt: now,
      );
      store.profiles['p_unverified'] = PartnerProfile(
        userId: 'p_unverified',
        kind: PartnerKind.outfit,
        verified: false,
        suspended: false,
        createdAt: now,
        updatedAt: now,
      );
      final photo = FakePartnerRepository(uid: 'photo_1', store: store);
      final pVerified = FakePartnerRepository(uid: 'p_verified', store: store);
      final pUnverified = FakePartnerRepository(uid: 'p_unverified', store: store);

      final l1 = await photo.invite(partnerId: 'p_verified');
      await pVerified.respond(linkId: l1.id, accept: true);

      final l2 = await photo.invite(partnerId: 'p_unverified');
      await pUnverified.respond(linkId: l2.id, accept: true);

      final list = await photo.listPhotographerPartners('photo_1');
      expect(list.map((p) => p.partnerId), ['p_verified']);
    });

    test('cancelPartnerLine zeros partner share and returns refundAmount', () async {
      final store = FakePartnerStore();
      store.bookingShares['b1'] = const [
        BookingPartyShare(
          partyId: 'photo_1',
          role: 'photographer',
          amountVnd: 1000000,
        ),
        BookingPartyShare(
          partyId: 'partner_1',
          role: 'partner',
          amountVnd: 400000,
        ),
      ];
      final repo = FakePartnerRepository(uid: 'cust_1', store: store);
      final res = await repo.cancelPartnerLine(
        bookingId: 'b1',
        partnerId: 'partner_1',
      );
      expect(res.refundAmount, 400000);
      expect(res.shares[1].status, 'cancelled');
      expect(res.shares[1].amountVnd, 0);
    });

    test('addPartnerLine returns checkout with expected amount', () async {
      final store = FakePartnerStore();
      store.addonPrices['addon_1'] = 250000;
      final repo = FakePartnerRepository(uid: 'cust_1', store: store);
      final res = await repo.addPartnerLine(
        bookingId: 'b1',
        addonId: 'addon_1',
        qty: 2,
        method: 'bank_qr',
      );
      expect(res.amount, 500000);
      expect(res.checkout.amount, 500000);
    });
  });
}
