// test/data/contracts/partner_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/partner/partner_repository.dart';

class PartnerHarness {
  const PartnerHarness({
    required this.as,
    required this.photographerId,
    required this.partnerId,
    required this.bookingWithPartnerLine,
  });

  /// The repository acting as [uid].
  final PartnerRepository Function(String uid) as;
  final String photographerId;
  final String partnerId;

  /// Returns a booking that has at least one partner add-on line and shares.
  final Future<Booking> Function() bookingWithPartnerLine;
}

void partnerRepositoryContract(
  String label,
  Future<PartnerHarness> Function() create,
) {
  group('$label PartnerRepository contract', () {
    test('becomePartner + getMyProfile', () async {
      final h = await create();
      final partner = h.as(h.partnerId);
      expect(await partner.getMyProfile(), isNull);

      final created = await partner.becomePartner(
        kind: PartnerKind.makeup,
        headline: 'Trang điểm cô dâu',
      );
      expect(created.userId, h.partnerId);
      expect(created.kind, PartnerKind.makeup);
      expect(created.headline, 'Trang điểm cô dâu');

      final fetched = await partner.getMyProfile();
      expect(fetched, isNotNull);
      expect(fetched!.userId, h.partnerId);
      expect(fetched.kind, PartnerKind.makeup);
      expect(fetched.headline, 'Trang điểm cô dâu');
    });

    test('invite then respond shows the link to both', () async {
      final h = await create();
      final photographer = h.as(h.photographerId);
      final partner = h.as(h.partnerId);

      await partner.becomePartner(kind: PartnerKind.makeup);
      final invited = await photographer.invite(partnerId: h.partnerId);
      expect(invited.photographerId, h.photographerId);
      expect(invited.partnerId, h.partnerId);
      expect(invited.status, PartnerLinkStatus.invited);

      final responded = await partner.respond(linkId: invited.id, accept: true);
      expect(responded.status, PartnerLinkStatus.active);

      final photoLinks = await photographer.watchLinks().first;
      expect(
        photoLinks.any(
          (l) => l.id == invited.id && l.status == PartnerLinkStatus.active,
        ),
        isTrue,
      );

      final partnerLinks = await partner.watchLinks().first;
      expect(
        partnerLinks.any(
          (l) => l.id == invited.id && l.status == PartnerLinkStatus.active,
        ),
        isTrue,
      );
    });

    test('endPartnerLink', () async {
      final h = await create();
      final photographer = h.as(h.photographerId);
      final partner = h.as(h.partnerId);

      await partner.becomePartner(kind: PartnerKind.transport);
      final invited = await photographer.invite(partnerId: h.partnerId);
      await partner.respond(linkId: invited.id, accept: true);

      await photographer.end(linkId: invited.id);
      final links = await photographer.watchLinks().first;
      expect(
        links.firstWhere((l) => l.id == invited.id).status,
        PartnerLinkStatus.ended,
      );
    });

    test(
      'booking with a partner line decodes shares that sum to the total',
      () async {
        final h = await create();
        final booking = await h.bookingWithPartnerLine();
        expect(booking.addons.any((a) => a.partnerId != null), isTrue);
        expect(booking.shares, isNotEmpty);
        final sum = booking.shares.fold<int>(0, (s, e) => s + e.amountVnd);
        expect(sum, booking.totalVnd);
      },
    );
  });
}
