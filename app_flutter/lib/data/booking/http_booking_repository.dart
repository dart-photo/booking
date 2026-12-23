// lib/data/booking/http_booking_repository.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/content/http_photographer_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';

/// `BookingRepository` over the booking-be API (#54). Reads are live through
/// the realtime topics of `BookingTopics` (an event only says "something
/// changed"; the list or booking is fetched again). Commands that create
/// records or move money carry an `Idempotency-Key`. A refusal leaves as a
/// [BookingException] with the server's `code` (and the blamed `field`); a code
/// the app does not know reads as [BookingErrorCode.unknown], a dropped
/// connection as [BookingErrorCode.network].
///
/// The chat of a booking opens on the server after the commit, so a command's
/// answer may not carry `chatId` yet: it arrives through [watchBooking] (the
/// `booking:<id>` topic fires when it is written). Nothing waits for it here.
class HttpBookingRepository implements BookingRepository {
  HttpBookingRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  static const _pageSize = 100;
  static const _maxPages = 20;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw BookingException(
        e.code == ApiException.malformed ? 'invalid_response' : e.code,
        field: e.field,
      );
    }
  }

  static Map<String, dynamic> _object(Object? json) => json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  /// Every page of one role's list, drafts left out (a draft is not a booking
  /// yet), rows the app cannot read left out.
  Future<List<Booking>> _list(String role) => _guard(() async {
    final out = <Booking>[];
    String? after;
    for (var i = 0; i < _maxPages; i++) {
      final page = _object(
        await _api.get(
          ApiPaths.bookings,
          query: {'role': role, 'limit': '$_pageSize', 'after': ?after},
        ),
      );
      out.addAll(
        listReported(page['items'], bookingFromJson, list: 'bookings'),
      );
      final next = page['next'];
      if (next is! String) break;
      after = next;
      if (i == _maxPages - 1) reportPageCap('bookings', _maxPages);
    }
    return [
      for (final b in out)
        if (b.status != BookingStatus.draft) b,
    ];
  });

  @override
  Stream<List<Booking>> watchCustomerBookings(String customerId) => watchQuery(
    topics: [BookingTopics.bookings(customerId)],
    channel: channel,
    fetch: () => _list('customer'),
  );

  @override
  Stream<List<Booking>> watchPhotographerBookings(String photographerId) =>
      watchQuery(
        topics: [BookingTopics.bookings(photographerId)],
        channel: channel,
        fetch: () => _list('provider'),
      );

  @override
  Stream<List<Booking>> watchAssignedBookings(String uid) => watchQuery(
    topics: [BookingTopics.assigned(uid)],
    channel: channel,
    fetch: () => _list('assignee'),
  );

  @override
  Stream<Booking?> watchBooking(String id) => watchQuery(
    topics: [BookingTopics.booking(id)],
    channel: channel,
    fetch: () => getBooking(id),
  );

  /// Null for a booking that does not exist or the caller is no party of: the
  /// server answers both alike.
  @override
  Future<Booking?> getBooking(String id) => _guard(() async {
    try {
      return bookingFromJson(await _api.get(ApiPaths.booking(id)));
    } on ApiException catch (e) {
      if (e.code == 'not_found' || e.code == 'permission_denied') return null;
      rethrow;
    }
  });

  /// Null while the contact is locked, absent, or not for this caller (a
  /// pending collaborator reads neither the booking nor its contact).
  @override
  Stream<BookingContactSnapshot?> watchBookingContact(String bookingId) =>
      watchQuery(
        topics: [BookingTopics.booking(bookingId)],
        channel: channel,
        fetch: () => _guard(() async {
          try {
            return bookingContactFromJson(
              await _api.get(ApiPaths.bookingContact(bookingId)),
            );
          } on ApiException catch (e) {
            if (e.code == 'not_found' ||
                e.code == 'permission_denied' ||
                e.code == 'contact_locked') {
              return null;
            }
            rethrow;
          }
        }),
      );

  @override
  Stream<List<BookingEventRecord>> watchEvents(String bookingId) => watchQuery(
    topics: [BookingTopics.booking(bookingId)],
    channel: channel,
    fetch: () => _guard(() async {
      final json = _object(await _api.get(ApiPaths.bookingEvents(bookingId)));
      return listReported(
        json['items'],
        (i) => bookingEventFromJson(i, bookingId),
        list: 'booking events',
      );
    }),
  );

  @override
  Stream<BookingMilestones?> watchMilestones(String bookingId) => watchQuery(
    topics: [BookingTopics.booking(bookingId)],
    channel: channel,
    fetch: () => _guard(
      () async => bookingMilestonesFromJson(
        await _api.get(ApiPaths.bookingMilestones(bookingId)),
      ),
    ),
  );

  @override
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
  }) => _guard(
    () async => bookingFromJson(
      await _api.post(
        ApiPaths.bookings,
        createBookingBody(
          photographerId: photographerId,
          serviceId: serviceId,
          day: day,
          start: start,
          place: place,
          note: note,
          expectedPrice: expectedPrice,
          addons: addons,
          pickup: pickup,
          expectedTotal: expectedTotal,
          spotScheduleId: spotScheduleId,
          slotOfferId: slotOfferId,
          entry: entry,
          backups: backups,
        ),
        idempotencyKey: newUlid(),
      ),
    ),
  );

  @override
  Future<List<BackupCandidate>> backupCandidates({
    required String photographerId,
    required String serviceId,
    required String day,
    required String start,
    required double lat,
    required double lng,
  }) => _guard(() async {
    final json = _object(
      await _api.get(
        ApiPaths.backupCandidates,
        query: {
          'photographerId': photographerId,
          'serviceId': serviceId,
          'day': day,
          'start': start,
          'lat': _coord(lat),
          'lng': _coord(lng),
        },
      ),
    );
    final items = json['items'];
    if (items is! List) throw const ApiException(200, ApiException.malformed);
    return [for (final i in items) _backupCandidate(i)];
  });

  /// At most 6 decimals (the contract allows 8), trailing zeros dropped.
  static String _coord(double v) {
    final s = v.toStringAsFixed(6);
    return s.contains('.')
        ? s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '')
        : s;
  }

  static BackupCandidate _backupCandidate(Object? json) {
    final m = _object(json);
    final photographer = photographerSummaryFromJson(m['photographer']);
    final serviceId = m['serviceId'];
    final serviceName = m['serviceName'];
    final price = m['price'];
    if (photographer == null ||
        serviceId is! String ||
        serviceName is! String ||
        price is! int) {
      throw const ApiException(200, ApiException.malformed);
    }
    return BackupCandidate(
      photographer: photographer,
      serviceId: serviceId,
      serviceName: serviceName,
      price: price,
    );
  }

  /// Every call is a new payment ("Tạo QR mới"), so every call has its own
  /// key; the server counts the attempts.
  @override
  Future<BookingCheckout> createPayment({
    required String bookingId,
    required PayMethod method,
  }) => _guard(() async {
    final res = _object(
      await _api.post(ApiPaths.bookingPayments(bookingId), {
        'method': method.code,
      }, idempotencyKey: newUlid()),
    );
    return checkoutFromJson(res['checkout']);
  });

  @override
  Future<CheckPaymentResponse> checkPayment({required String bookingId}) =>
      _guard(() async {
        final res = _object(
          await _api.post(ApiPaths.bookingPaymentsCheck(bookingId), const {}),
        );
        final paid = res['paid'];
        if (paid is! bool) {
          throw const ApiException(200, ApiException.malformed);
        }
        final booking = res['booking'];
        return CheckPaymentResponse(
          paid: paid,
          booking: booking == null ? null : bookingFromJson(booking),
        );
      });

  @override
  Future<String> confirmFakePayment({
    required String paymentId,
    FakeTransferKind kind = FakeTransferKind.exact,
  }) => _guard(() async {
    final res = _object(
      await _api.post(ApiPaths.paymentFakeConfirm(paymentId), {
        'kind': kind.code,
      }, idempotencyKey: newUlid()),
    );
    final outcome = res['outcome'];
    if (outcome is! String) {
      throw const ApiException(200, ApiException.malformed);
    }
    return outcome;
  });

  @override
  Future<Booking> transitionBooking({
    required String bookingId,
    required String action,
    String? reason,
    bool keepTickets = false,
  }) => _guard(
    () async => bookingFromJson(
      await _api.post(
        ApiPaths.bookingTransitions(bookingId),
        transitionBookingBody(action, reason: reason, keepTickets: keepTickets),
        idempotencyKey: newUlid(),
      ),
    ),
  );

  @override
  Future<BookingStatus> answerShootHappened(
    String bookingId, {
    required bool happened,
  }) => _guard(
    () async => bookingFromJson(
      await _api.post(ApiPaths.bookingShootAnswer(bookingId), {
        'happened': happened,
      }),
    ).status,
  );

  /// `cancelLateDelivery` (#55): the customer cancels a late delivery and the
  /// second milestone is refunded; the answer is the customer's booking, whose
  /// `deliveryCancel` carries the `refundedAmount`.
  @override
  Future<Booking> cancelLateDelivery({required String bookingId}) =>
      _guard(() async {
        final res = _object(
          await _api.post(
            ApiPaths.deliveryCancelLate(bookingId),
            const {},
            idempotencyKey: newUlid(),
          ),
        );
        return bookingFromJson(res['booking']);
      });

  Future<Booking> _studio(String path, Map<String, Object?> body) =>
      _guard(() async => bookingFromJson(await _api.post(path, body)));

  @override
  Future<Booking> assign(
    String bookingId,
    String assigneeId, {
    bool collaborator = false,
    int? agreedFee,
  }) => _studio(
    ApiPaths.bookingAssign(bookingId),
    assignBookingBody(assigneeId, collaborator: collaborator, agreedFee: agreedFee),
  );

  @override
  Future<Booking> requestChange(String bookingId, {String? note}) =>
      _studio(ApiPaths.bookingChangeRequest(bookingId), {'note': ?note});

  @override
  Future<Booking> declineChange(String bookingId, String reason) => _studio(
    ApiPaths.bookingChangeRequestDecline(bookingId),
    {'reason': reason},
  );

  @override
  Future<Booking> returnAssignment(String bookingId, {String? reason}) =>
      _studio(ApiPaths.bookingAssignmentReturn(bookingId), {'reason': ?reason});
}
