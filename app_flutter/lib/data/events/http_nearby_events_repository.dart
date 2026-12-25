// lib/data/events/http_nearby_events_repository.dart
import 'package:photobooking/data/events/event_http_support.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/events/event_wire.dart';
import 'package:photobooking/data/events/nearby_events_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// `NearbyEventsRepository` over the booking-be API (#56): `GET
/// /v1/events/nearby` for cells, `GET /v1/events/upcoming` for the open list
/// and `GET /v1/events/nearby/count` for the Explore number. Only geohash
/// prefixes are sent, never coordinates.
class HttpNearbyEventsRepository implements NearbyEventsRepository {
  HttpNearbyEventsRepository({required this.api});

  final ApiClient api;

  /// The contract takes at most 32 cells per call and 100 rows per page.
  static const _maxCells = 32;
  static const _maxPage = 100;

  @override
  Future<List<EventSummary>> inCells(
    List<String> cells, {
    required DateTime from,
    int limit = 100,
  }) => guardEvent(() async {
    final unique = cells.toSet().toList();
    final byId = <String, EventSummary>{};
    for (var i = 0; i < unique.length; i += _maxCells) {
      final chunk = unique.skip(i).take(_maxCells).join(',');
      // [limit] is a page size here: every page is read so the caller can
      // filter by distance without losing events inside a cell.
      final rows = await allPages(
        api,
        ApiPaths.eventsNearby,
        eventSummaryFromJson,
        query: {
          'cells': chunk,
          'from': from.toUtc().toIso8601String(),
          'limit': '${limit.clamp(1, _maxPage)}',
        },
      );
      for (final e in rows) {
        byId[e.id] = e;
      }
    }
    return byId.values.toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
  });

  @override
  Future<List<EventSummary>> upcoming({
    required DateTime from,
    int limit = 20,
  }) => guardEvent(() async {
    final page = await api.get(
      ApiPaths.eventsUpcoming,
      query: {
        'from': from.toUtc().toIso8601String(),
        'limit': '${limit.clamp(1, _maxPage)}',
      },
    );
    return eventPageFromJson(page).events;
  });

  @override
  Future<int> countCreatedSince({
    List<String>? cells,
    DateTime? since,
    int cap = 10,
  }) => guardEvent(() async {
    final json = asObject(
      await api.get(
        ApiPaths.eventsNearbyCount,
        query: {
          if (cells != null && cells.isNotEmpty)
            'cells': cells.toSet().take(_maxCells).join(','),
          if (since != null) 'since': since.toUtc().toIso8601String(),
          'cap': '${cap.clamp(1, 999)}',
        },
      ),
    );
    final n = json['count'];
    if (n is! num) throw const ApiException(200, ApiException.malformed);
    return n.toInt() < cap ? n.toInt() : cap;
  });
}
