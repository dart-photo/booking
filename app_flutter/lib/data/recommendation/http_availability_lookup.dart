// lib/data/recommendation/http_availability_lookup.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/recommendation/availability_lookup.dart';

/// `AvailabilityLookup` over the booking-be API: one read of
/// `/v1/photographers/{id}/availability` for the single day, per photographer.
/// A day the app cannot read fails the lookup (never shown free by mistake).
class HttpAvailabilityLookup implements AvailabilityLookup {
  HttpAvailabilityLookup(this._api);
  final ApiClient _api;

  DayAvailability _state(DayState s) => switch (s) {
    DayState.pending => DayAvailability.pending,
    DayState.off => DayAvailability.off,
    // booked, full and any state the app does not know: unavailable rather
    // than offering a day that may be taken.
    _ => DayAvailability.booked,
  };

  @override
  Future<Map<String, DayAvailability>> on(
    String dayKey,
    Iterable<String> photographerIds,
  ) async {
    final ids = photographerIds.toSet().toList();
    final answers = await Future.wait([
      for (final id in ids)
        _api.get(
          ApiPaths.availability(id),
          query: {'from': dayKey, 'to': dayKey},
        ),
    ]);
    final out = <String, DayAvailability>{};
    for (var i = 0; i < ids.length; i++) {
      final json = answers[i];
      final items = json is Map<String, dynamic> ? json['items'] : null;
      if (items is! List) throw const ApiException(200, ApiException.malformed);
      for (final item in items) {
        final day = availabilityDayFromJson(item);
        if (dayKeyOf(day.day) == dayKey) out[ids[i]] = _state(day.state);
      }
    }
    return out;
  }
}
