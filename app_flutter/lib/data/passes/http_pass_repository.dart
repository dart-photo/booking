// lib/data/passes/http_pass_repository.dart
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/passes/pass_repository.dart';

/// `PassRepository` over the booking-be API (#54). A customer's pass is read
/// through its booking (`booking:<id>`) or ticket (`event_registration:<id>`)
/// topic and is null until it exists; a scan is `scanPass`. A refusal leaves
/// as a [PassError] with the details of the refusal (`day`, `opensAt`, `at`).
///
/// A ticket bought before passes existed has no pass on the server: the
/// Firestore adapter's fallback to the registration's legacy public
/// `ticketCode` has no API counterpart, so such a ticket reads null here.
class HttpPassRepository implements PassRepository {
  HttpPassRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  static bool _validId(String id) => id.isNotEmpty && !id.contains('/');

  static DateTime? _date(String? v) =>
      v == null ? null : DateTime.tryParse(v)?.toUtc();

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      final d = e.details;
      throw PassError(
        passErrorCodeOf(e.code),
        day: d?['day'],
        opensAt: _date(d?['opensAt']),
        at: _date(d?['at']),
      );
    }
  }

  Future<String?> _code(String path) => _guard(() async {
    try {
      return passCodeFromJson(await _api.get(path));
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  });

  @override
  Stream<String?> watchBookingPass(String bookingId) {
    if (!_validId(bookingId)) return Stream.value(null);
    return watchQuery(
      topics: [BookingTopics.booking(bookingId)],
      channel: channel,
      fetch: () => _code(ApiPaths.bookingPass(bookingId)),
    );
  }

  @override
  Stream<String?> watchRegistrationPass(String eventId, String regId) {
    if (!_validId(eventId) || !_validId(regId)) return Stream.value(null);
    return watchQuery(
      topics: [BookingTopics.eventRegistration(regId)],
      channel: channel,
      fetch: () => _code(ApiPaths.registrationPass(eventId, regId)),
    );
  }

  @override
  Future<ScanResult> scan(String code) => _guard(() async {
    final send = normalizePassCode(code) ?? code.trim().toUpperCase();
    return scanResultFromJson(
      await _api.post(ApiPaths.passScan, {
        'code': send,
      }, idempotencyKey: newUlid()),
    );
  });
}
