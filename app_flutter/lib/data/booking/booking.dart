import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/booking/studio_booking.dart';
import 'package:photobooking/data/organizer/organizer.dart';

export 'package:photobooking/data/booking/studio_booking.dart';

part 'booking.freezed.dart';
part 'booking.g.dart';

enum EscrowStatus {
  held,
  released,
  disputed,
  refunded,
  @JsonValue('partially_refunded')
  partiallyRefunded,
}

/// Where a booking's day price came from (server-written).
enum PriceKind {
  /// The package price.
  base,

  /// A price rule of the package (its name is `ruleName`).
  rule,
}

@freezed
abstract class BookingServiceSnapshot with _$BookingServiceSnapshot {
  const factory BookingServiceSnapshot({
    required String name,

    /// The price of the booking day.
    required int price,
    required int durationMinutes,

    /// `rule` when a price rule set [price]; old bookings are `base`.
    @Default(PriceKind.base)
    @JsonKey(unknownEnumValue: PriceKind.base)
    PriceKind priceKind,

    /// The name of the rule that set [price], when it has one.
    String? ruleName,
  }) = _BookingServiceSnapshot;

  factory BookingServiceSnapshot.fromJson(Map<String, dynamic> json) =>
      _$BookingServiceSnapshotFromJson(json);
}

@freezed
abstract class BookingPlace with _$BookingPlace {
  const factory BookingPlace({required String name, double? lat, double? lng}) =
      _BookingPlace;

  factory BookingPlace.fromJson(Map<String, dynamic> json) =>
      _$BookingPlaceFromJson(json);
}

/// One add-on line of a booking: the snapshot taken when it was created
/// (`amount = unitPrice × qty`).
@freezed
abstract class BookingAddonLine with _$BookingAddonLine {
  const factory BookingAddonLine({
    required String addonId,
    required AddonKind kind,
    required String name,
    required AddonUnit unit,
    required int unitPrice,
    required int qty,
    required int amount,
    String? partnerId,
    String? partnerName,
  }) = _BookingAddonLine;

  factory BookingAddonLine.fromJson(Map<String, dynamic> json) =>
      _$BookingAddonLineFromJson(json);
}

/// One party's share of a booking's funds (photographer or partner).
@freezed
abstract class BookingPartyShare with _$BookingPartyShare {
  const factory BookingPartyShare({
    required String partyId,
    required String role,
    required int amountVnd,
    @Default('active') String status,
  }) = _BookingPartyShare;

  factory BookingPartyShare.fromJson(Map<String, dynamic> json) =>
      _$BookingPartyShareFromJson(json);
}

@freezed
abstract class BookingCancel with _$BookingCancel {
  const factory BookingCancel({
    required String by,
    String? reason,
    required DateTime at,
    required int refundPercent,
  }) = _BookingCancel;

  factory BookingCancel.fromJson(Map<String, dynamic> json) =>
      _$BookingCancelFromJson(json);
}

@freezed
abstract class DeliveryCancel with _$DeliveryCancel {
  const factory DeliveryCancel({
    required DateTime at,
    required DateTime dueAt,
    required int refundedAmount,
  }) = _DeliveryCancel;

  factory DeliveryCancel.fromJson(Map<String, dynamic> json) =>
      _$DeliveryCancelFromJson(json);
}

@freezed
abstract class BookingContactSnapshot with _$BookingContactSnapshot {
  const factory BookingContactSnapshot({
    required String name,
    String? phone,
    @Default(true) bool allowZalo,
    @Default(false) bool allowWhatsApp,
    DateTime? redactedAt,
  }) = _BookingContactSnapshot;

  factory BookingContactSnapshot.fromJson(Map<String, dynamic> json) =>
      _$BookingContactSnapshotFromJson(json);
}

@freezed
abstract class BookingEventRecord with _$BookingEventRecord {
  const factory BookingEventRecord({
    required String id,
    required String bookingId,
    required BookingStatus status,
    required DateTime at,
    String? actorId,
  }) = _BookingEventRecord;

  factory BookingEventRecord.fromJson(Map<String, dynamic> json) =>
      _$BookingEventRecordFromJson(json);
}

@freezed
abstract class PhotoNote with _$PhotoNote {
  const factory PhotoNote({
    required int sampleIndex,
    required String note,
  }) = _PhotoNote;

  factory PhotoNote.fromJson(Map<String, dynamic> json) =>
      _$PhotoNoteFromJson(json);
}

@freezed
abstract class ExtraRound with _$ExtraRound {
  const factory ExtraRound({
    required String status,
    required DateTime at,
    String? note,
    @Default(<PhotoNote>[]) List<PhotoNote> photoNotes,
  }) = _ExtraRound;

  factory ExtraRound.fromJson(Map<String, dynamic> json) =>
      _$ExtraRoundFromJson(json);
}

/// #430: a backup photographer of a booking ahead, with the package the
/// backup would shoot priced for the booking day (integer VND, never above the
/// main package's price). The server tries them in order when the current
/// photographer declines or lets the request expire.
@freezed
abstract class BookingBackup with _$BookingBackup {
  const factory BookingBackup({
    required String photographerId,
    required String serviceId,
    required int price,
  }) = _BookingBackup;

  factory BookingBackup.fromJson(Map<String, dynamic> json) =>
      _$BookingBackupFromJson(json);
}

/// Entry tickets bought with the booking (S30 Decision 15, `bookings/{id}.entry`):
/// the customer's lines plus the provider's ticket unless waived.
@freezed
abstract class BookingEntry with _$BookingEntry {
  const factory BookingEntry({
    required String eventId,
    required String visitDay,

    /// The held/paid registration of the tickets; null until `createPayment`.
    String? registrationId,
    @Default(<EntryLine>[]) List<EntryLine> items,

    /// A ticket for the photographer is in [items].
    @Default(false) bool providerTicket,

    /// The resident's waiver at booking time (S04.03-entry lines).
    @Default(false) bool waivedProvider,
    @Default(false) bool waivedGuests,
    @Default(0) int waivedGuestCount,

    /// Integer VND of the tickets line.
    @Default(0) int amount,
  }) = _BookingEntry;
}

/// The `createBooking.entry` request: the customer's ticket picks for the
/// booking day; the server adds the provider's ticket and prices the lines.
class BookingEntryRequest {
  const BookingEntryRequest({
    required this.eventId,
    required this.visitDay,
    required this.items,
  });

  final String eventId;
  final String visitDay;
  final List<EntryItem> items;

  Map<String, Object?> toCallable() => {
    'eventId': eventId,
    'visitDay': visitDay,
    'items': [for (final i in items) i.toCallable()],
  };
}

@freezed
abstract class Booking with _$Booking {
  const Booking._();

  /// What the customer pays: package price + Σ add-on amounts.
  int get totalVnd =>
      addons.fold(serviceSnapshot.price, (total, l) => total + l.amount);

  /// What the one VietQR asks for: [totalVnd] plus the entry tickets bought
  /// with the booking (the group payment, Decision 6).
  int get payTotalVnd => totalVnd + (entry?.amount ?? 0);

  /// The booking has a meeting pass (paid after S30, not instant): the scan
  /// comes before "Đã chụp xong" (Decision 14).
  bool get hasPass => passCode4 != null;

  const factory Booking({
    required String id,
    required String customerId,
    required String photographerId,
    required String serviceId,
    required BookingServiceSnapshot serviceSnapshot,
    required String day,
    required String start,
    required String end,
    required BookingPlace place,
    String? note,

    /// Add-on snapshot lines (S04.03, S05.02); empty on old bookings.
    @Default(<BookingAddonLine>[]) List<BookingAddonLine> addons,

    /// Per-party revenue shares (photographer + partners); empty on old bookings.
    @Default(<BookingPartyShare>[]) List<BookingPartyShare> shares,

    /// Pick-up address, only with a `transport` add-on; two parties read it.
    BookingPlace? pickup,
    required BookingStatus status,
    required int deposit,
    required int remaining,

    /// be#202: the platform fee a spot contribution reward takes off
    /// [deposit]: a preview on a draft, the payment's own afterwards; null
    /// without one. Shown to the customer only, never on a provider's view.
    int? discountVnd,
    EscrowStatus? escrowStatus,
    int? depositRefunded,
    String? depositProvider,
    DateTime? depositPaidAt,
    DateTime? depositRefundedAt,
    DateTime? acceptDeadline,
    BookingCancel? cancel,
    DateTime? shotAt,
    DateTime? deliveredAt,
    DateTime? approvedAt,
    DateTime? checkUntil,
    DateTime? autoApproveAt,
    DateTime? autoApproveNoticeAt,
    DateTime? samplesPurgeAfter,
    @Default(0) int deliveryRound,
    @Default(7) int deliveryDays,
    DeliveryCancel? deliveryCancel,
    @Default(1) int revisionsIncluded,
    @Default(0) int revisionsUsed,
    @Default(0) int revisionsGranted,
    ExtraRound? extraRound,
    @Default(false) bool samplesPurged,
    DateTime? completedAt,
    DateTime? reviewedAt,
    String? chatId,
    String? spotId,
    String? spotScheduleId,
    String? slotOfferId,
    String? source,
    String? jobId,
    String? quoteId,

    /// The open or resolved dispute of this booking (S18, server mirror).
    String? disputeId,

    /// The studio part (#136); null for an individual booking.
    StudioBookingInfo? studio,

    /// S30: the photographer's scan (`upcoming → shooting`).
    DateTime? checkedInAt,

    /// S30 "Buổi chụp có diễn ra không?": asked at, answer by, answered no.
    DateTime? shootQuestionAt,
    DateTime? shootQuestionUntil,
    DateTime? shootDeniedAt,

    /// The last 4 random characters of the pass (the code itself is in
    /// `private/pass`, customer only); null without a pass.
    String? passCode4,

    /// The group payment that pays the booking with its tickets.
    String? groupId,

    /// Entry tickets bought with the booking. Not part of the JSON form.
    @JsonKey(includeFromJson: false, includeToJson: false) BookingEntry? entry,

    /// A policy refund waits for the customer to choose the account it goes
    /// to (S22.04; server mirror, #141). S05.02 shows the refund card.
    @Default(false) bool refundAccountNeeded,

    /// What S04.04 pays: mirror of `bookings/{id}.checkout`, set while a draft
    /// waits for its payment. Not part of the JSON form.
    @JsonKey(includeFromJson: false, includeToJson: false)
    BookingCheckout? checkout,

    /// Until when the draft can still be paid (API only).
    DateTime? payableUntil,

    /// #430: the backups still to try, in order (customer only; [] without).
    @Default(<BookingBackup>[]) List<BookingBackup> backups,

    /// #430: how many times the request moved to a backup photographer.
    @Default(0) int forwardCount,
    @Default(1) int version,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) = _Booking;

  factory Booking.fromJson(Map<String, dynamic> json) =>
      _$BookingFromJson(json);
}

/// What the customer paid (or pays) for the booking itself: the price less
/// the contribution discount. Customer views and refunds count from it;
/// provider views keep [Booking.deposit].
extension BookingPaid on Booking {
  int get paidVnd => deposit - (discountVnd ?? 0);
}
