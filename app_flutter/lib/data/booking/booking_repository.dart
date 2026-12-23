import 'dart:io' show SocketException;

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/booking/booking_milestones.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/payments/payments_repository.dart';

export 'package:photobooking/data/booking/booking_milestones.dart';
export 'package:photobooking/data/payments/payments_repository.dart'
    show FakeTransferKind;

class BookingException implements Exception {
  const BookingException(this.code, {this.field});
  final String code;
  final String? field;

  @override
  String toString() =>
      field == null ? 'BookingException($code)' : 'BookingException($code, $field)';
}

enum BookingErrorCode {
  dayTaken,
  phoneRequired,

  /// be#67: the free orders are used up and the data is not standardised.
  normalisationRequired,
  priceChanged,
  notEligible,
  alreadyDelivered,
  notLate,
  notAcceptingOrders,
  blocked,
  deadlinePassed,
  conflict,
  permissionDenied,
  notFound,
  invalidArgument,
  paymentAttemptsExceeded,
  addonChanged,
  addonNotApplicable,
  pickupRequired,
  outsideSchedule,
  slotTaken,
  spotArchived,

  /// S30: the booking's ticket day is closed / sold out (`createBooking.entry`,
  /// `createPayment` of a booking with tickets).
  dayClosed,
  soldOutDay,

  /// #430: a chosen backup photographer can no longer take the booking
  /// (`backup_unavailable`, 409); S04.03 asks to choose again.
  backupUnavailable,
  network,
  unknown,
}

BookingErrorCode bookingErrorOf(Object error) {
  if (error is SocketException) {
    return BookingErrorCode.network;
  }
  if (error is BookingException) {
    return _codeToBookingError(error.code, field: error.field);
  }
  final errType = error.runtimeType.toString();
  if (errType.contains('FunctionsException')) {
    dynamic dyn = error;
    try {
      final code = dyn.code;
      if (code == 'unavailable' || code == 'deadline-exceeded') {
        return BookingErrorCode.network;
      }
      final details = dyn.details;
      final field = details is Map && details['field'] is String
          ? details['field'] as String
          : null;
      if (details is Map && details['code'] is String) {
        return _codeToBookingError(details['code'] as String, field: field);
      }
      if (dyn.message is String) {
        return _codeToBookingError(dyn.message as String, field: field);
      }
    } catch (_) {}
  }
  return BookingErrorCode.unknown;
}

BookingErrorCode _codeToBookingError(String code, {String? field}) {
  switch (code) {
    case 'day_taken':
      return BookingErrorCode.dayTaken;
    case 'phone_required':
      return BookingErrorCode.phoneRequired;
    case 'normalisation_required':
      return BookingErrorCode.normalisationRequired;
    case 'price_changed':
      return BookingErrorCode.priceChanged;
    case 'not_eligible':
    case 'failed-precondition':
      if (field == 'delivered') return BookingErrorCode.alreadyDelivered;
      if (field == 'not_late') return BookingErrorCode.notLate;
      return BookingErrorCode.notEligible;
    case 'already_delivered':
      return BookingErrorCode.alreadyDelivered;
    case 'not_late':
      return BookingErrorCode.notLate;
    case 'not_accepting_orders':
      return BookingErrorCode.notAcceptingOrders;
    case 'blocked':
      return BookingErrorCode.blocked;
    case 'deadline_passed':
      return BookingErrorCode.deadlinePassed;
    case 'conflict':
    case 'aborted':
      return BookingErrorCode.conflict;
    case 'permission_denied':
    case 'permission-denied':
      return BookingErrorCode.permissionDenied;
    case 'not_found':
    case 'not-found':
      return BookingErrorCode.notFound;
    case 'invalid_argument':
    case 'invalid-argument':
      return BookingErrorCode.invalidArgument;
    case 'payment_attempts_exceeded':
      return BookingErrorCode.paymentAttemptsExceeded;
    case 'addon_changed':
      return BookingErrorCode.addonChanged;
    case 'addon_not_applicable':
      return BookingErrorCode.addonNotApplicable;
    case 'pickup_required':
      return BookingErrorCode.pickupRequired;
    case 'outside_schedule':
      return BookingErrorCode.outsideSchedule;
    case 'slot_taken':
      return BookingErrorCode.slotTaken;
    case 'spot_archived':
      return BookingErrorCode.spotArchived;
    case 'day_closed':
      return BookingErrorCode.dayClosed;
    case 'sold_out_day':
      return BookingErrorCode.soldOutDay;
    case 'backup_unavailable':
      return BookingErrorCode.backupUnavailable;
    case 'unavailable':
    case 'deadline-exceeded':
    case 'network':
      return BookingErrorCode.network;
    default:
      return BookingErrorCode.unknown;
  }
}

/// The `assignBooking` payload: a member keeps S26's two fields; a
/// collaborator adds `assigneeKind` and `agreedFee` (#151 Decision 13).
Map<String, Object?> assignBookingPayload(
  String bookingId,
  String assigneeId, {
  bool collaborator = false,
  int? agreedFee,
}) => {
  'bookingId': bookingId,
  'assigneeId': assigneeId,
  if (collaborator) ...{'assigneeKind': 'collaborator', 'agreedFee': agreedFee},
};

/// Answer of `checkPayment`: whether the booking is paid and its current state.
class CheckPaymentResponse {
  const CheckPaymentResponse({required this.paid, this.booking});

  final bool paid;
  final Booking? booking;
}

enum BookingRole { customer, photographer }

enum BookingAction {
  accept,
  decline,
  cancel,
  complete,
  markShot,

  /// The customer cancels a studio booking with a 100% refund because the
  /// studio broke its assignee promise (#136 Decision 12).
  cancelStudioFault;

  String get code => switch (this) {
    markShot => 'mark_shot',
    cancelStudioFault => 'cancel_studio_fault',
    _ => name,
  };
}

/// #430: a photographer the customer may add as a backup at S04.03, with the
/// package the backup would shoot priced for the booking day (integer VND).
class BackupCandidate {
  const BackupCandidate({
    required this.photographer,
    required this.serviceId,
    required this.serviceName,
    required this.price,
  });

  final PhotographerSummary photographer;
  final String serviceId;
  final String serviceName;
  final int price;

  @override
  bool operator ==(Object other) =>
      other is BackupCandidate &&
      other.photographer.id == photographer.id &&
      other.serviceId == serviceId &&
      other.serviceName == serviceName &&
      other.price == price;

  @override
  int get hashCode => Object.hash(photographer.id, serviceId, serviceName, price);
}

abstract class BookingRepository {
  /// Watches a single booking by id.
  Stream<Booking?> watchBooking(String id);

  /// Gets a single booking by id.
  Future<Booking?> getBooking(String id);

  /// Watches customer's bookings (party = customer).
  Stream<List<Booking>> watchCustomerBookings(String customerId);

  /// Watches photographer's bookings (party = photographer).
  Stream<List<Booking>> watchPhotographerBookings(String photographerId);

  /// Watches bookings a studio assigned to [uid] (`assigneeId == uid` and
  /// `assignStatus == assigned`), drafts dropped. A collaborator's pending
  /// S27 offer is not listed. The studio stays the booking's
  /// `photographerId`.
  Stream<List<Booking>> watchAssignedBookings(String uid);

  /// Watches the private contact snapshot for a booking.
  Stream<BookingContactSnapshot?> watchBookingContact(String bookingId);

  /// `bookings/{id}/events`, oldest first (4a writes them; the read rule is added in Task 1).
  Stream<List<BookingEventRecord>> watchEvents(String bookingId);

  /// `bookings/{id}/milestones/{shoot,delivery}` read model (#152 / #207).
  Stream<BookingMilestones?> watchMilestones(String bookingId);

  /// Creates a draft booking. [addons] are picks (the server prices them),
  /// [pickup] is required with a transport pick, [expectedTotal] is the total
  /// the customer saw (a staleness check, never a price). [entry] buys entry
  /// tickets for the booking day with it (S04.03-entry; the payment is then
  /// a group, `Booking.groupId`). [backups] (#430, at most two, plain package
  /// bookings only) are tried in order when the photographer declines or lets
  /// the request expire.
  Future<Booking> createBooking({
    required String photographerId,
    required String serviceId,
    required String day,
    required String start,
    required BookingPlace place,
    String? note,
    int? expectedPrice,
    List<AddonPick> addons = const [],
    BookingPlace? pickup,
    int? expectedTotal,
    String? spotScheduleId,
    String? slotOfferId,
    BookingEntryRequest? entry,
    List<({String photographerId, String serviceId})> backups = const [],
  });

  /// #430: up to 10 photographers free on [day] who could take a booking of
  /// [serviceId] of [photographerId] at [start] near ([lat], [lng]) for the
  /// same or a lower price (`GET /v1/bookings/backup-candidates`), most
  /// responsive first.
  Future<List<BackupCandidate>> backupCandidates({
    required String photographerId,
    required String serviceId,
    required String day,
    required String start,
    required double lat,
    required double lng,
  });

  /// Starts (or restarts, "Tạo QR mới") the payment of a draft booking. The
  /// booking's `checkout` mirrors the answer. At most 3 per booking, then
  /// [BookingErrorCode.paymentAttemptsExceeded].
  Future<BookingCheckout> createPayment({
    required String bookingId,
    required PayMethod method,
  });

  /// Asks the server to check the current payment with the provider
  /// ("Kiểm tra lại"); never creates one.
  Future<CheckPaymentResponse> checkPayment({required String bookingId});

  /// Simulates a bank transfer to [paymentId] (dev/test only, refused by the
  /// server elsewhere) and returns the outcome code (`paid`, `partial`,
  /// `paid_with_refund`, `needs_review`, ...).
  Future<String> confirmFakePayment({
    required String paymentId,
    FakeTransferKind kind = FakeTransferKind.exact,
  });

  /// Transitions booking lifecycle state. [keepTickets] (S05.03 "Giữ vé vào
  /// cửa") keeps the paid entry tickets of a customer `cancel`.
  Future<Booking> transitionBooking({
    required String bookingId,
    required String action,
    String? reason,
    bool keepTickets = false,
  });

  /// S05.02-askshot: the customer answers "Buổi chụp có diễn ra không?"
  /// (`true` → `shot`; `false` keeps it `upcoming` for the dispute). Returns
  /// the booking's status after the answer.
  Future<BookingStatus> answerShootHappened(
    String bookingId, {
    required bool happened,
  });

  /// Cancels the delivery part of a late `shot` booking and refunds milestone 2
  /// (`cancelLateDelivery`, S05.08).
  Future<Booking> cancelLateDelivery({required String bookingId});

  // ── Studio bookings (#136); refusals throw [BookingException] with the
  // server code (`day_taken`, `not_accepting_orders`, `conflict`, ...). ──

  /// The studio names (or changes) who shoots (`assignBooking`, S26.04). A
  /// [collaborator] (S27.04-collab) gets an offer with the [agreedFee]
  /// (integer VND) instead; the fee is stored outside the booking.
  Future<Booking> assign(
    String bookingId,
    String assigneeId, {
    bool collaborator = false,
    int? agreedFee,
  });

  /// The customer's one request to change the assignee
  /// (`requestAssigneeChange`, S26.05).
  Future<Booking> requestChange(String bookingId, {String? note});

  /// The studio keeps the assignee and says why (`declineAssigneeChange`).
  Future<Booking> declineChange(String bookingId, String reason);

  /// The assignee hands the job back to the studio (`returnAssignment`).
  Future<Booking> returnAssignment(String bookingId, {String? reason});
}
