// lib/data/partner/partner_repository.dart
import 'package:photobooking/data/partner/partner.dart';

export 'package:photobooking/data/partner/partner.dart';

/// A failed partner operation with the server's error code and optional field.
class PartnerException implements Exception {
  const PartnerException(this.code, {this.field});
  final String code;
  final String? field;

  @override
  String toString() => 'PartnerException($code, $field)';
}

/// Partner profiles, photographer–partner links, earnings, and booking
/// partner-line mutations.
abstract class PartnerRepository {
  /// Returns the signed-in user's partner profile, or `null` if not registered
  /// as a partner.
  Future<PartnerProfile?> getMyProfile();

  /// Registers or updates the signed-in user's partner profile.
  Future<PartnerProfile> becomePartner({
    required PartnerKind kind,
    String? headline,
  });

  /// Invites [partnerId] to link with the signed-in photographer.
  Future<PartnerLink> invite({required String partnerId});

  /// Accepts or declines an invitation [linkId] as the invited partner.
  Future<PartnerLink> respond({required String linkId, required bool accept});

  /// Ends an existing partner link [linkId].
  Future<void> end({required String linkId});

  /// Watches partner links for the signed-in photographer or partner.
  Stream<List<PartnerLink>> watchLinks();

  /// Lists active verified partners linked to [photographerId].
  Future<List<PhotographerPartnerSummary>> listPhotographerPartners(
    String photographerId,
  );

  /// Watches the signed-in partner's earnings summary across bookings.
  Stream<PartnerEarningsSummary> watchEarnings();

  /// Cancels a partner's add-on line on a paid booking.
  Future<CancelPartnerLineResult> cancelPartnerLine({
    required String bookingId,
    required String partnerId,
    String? idempotencyKey,
  });

  /// Adds a partner add-on line after payment, creating a top-up payment.
  Future<AddPartnerLineResult> addPartnerLine({
    required String bookingId,
    required String addonId,
    required int qty,
    required String method,
    String? idempotencyKey,
  });
}
