// lib/data/photographer/http_availability_repository.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/photographer/availability_repository.dart';

/// `AvailabilityRepository` over the booking-be API (#54). The non-free days
/// of a photographer are public and live through `availability:<uid>`. The
/// server reads at most 124 days and writes at most 62 per list at a time, so
/// longer ranges and lists go in slices. A refused write leaves as the
/// [ApiException] of the server's code (`conflict` for a booked day).
///
/// A day the app cannot read fails the whole read: dropping it would show a
/// blocked day as free.
class HttpAvailabilityRepository implements AvailabilityRepository {
  HttpAvailabilityRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  static const _maxReadDays = 124;
  static const _maxWriteDays = 62;

  Future<Map<DateTime, AvailabilityDay>> _read(
    String uid,
    DateTime from,
    DateTime to,
  ) async {
    final out = <DateTime, AvailabilityDay>{};
    var start = calendarDay(from);
    final end = calendarDay(to);
    while (!start.isAfter(end)) {
      var stop = start.add(const Duration(days: _maxReadDays - 1));
      if (stop.isAfter(end)) stop = end;
      final json = await _api.get(
        ApiPaths.availability(uid),
        query: {'from': dayKeyOf(start), 'to': dayKeyOf(stop)},
      );
      final items = json is Map<String, dynamic> ? json['items'] : null;
      if (items is! List) {
        throw const ApiException(200, ApiException.malformed);
      }
      for (final item in items) {
        final day = availabilityDayFromJson(item);
        out[day.day] = day;
      }
      start = stop.add(const Duration(days: 1));
    }
    return out;
  }

  @override
  Stream<Map<DateTime, AvailabilityDay>> watchRange(
    String uid, {
    required DateTime from,
    required DateTime to,
  }) => watchQuery(
    topics: [BookingTopics.availability(uid)],
    channel: channel,
    fetch: () => _read(uid, from, to),
  );

  Future<void> _write(String uid, Iterable<DateTime> days, String list) async {
    final keys = {for (final d in days) dayKeyOf(calendarDay(d))}.toList();
    for (var i = 0; i < keys.length; i += _maxWriteDays) {
      final chunk = keys.sublist(
        i,
        i + _maxWriteDays > keys.length ? keys.length : i + _maxWriteDays,
      );
      await _api.put(ApiPaths.availability(uid), {
        'off': list == 'off' ? chunk : <String>[],
        'clear': list == 'clear' ? chunk : <String>[],
      });
    }
  }

  @override
  Future<void> markOff(String uid, Iterable<DateTime> days) =>
      _write(uid, days, 'off');

  @override
  Future<void> clearOff(String uid, Iterable<DateTime> days) =>
      _write(uid, days, 'clear');
}
