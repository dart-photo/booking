// lib/data/spots/http_spot_repository.dart
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/wire_post.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/events/event_wire.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_repository.dart';
import 'package:photobooking/data/spots/spot_shape.dart';
import 'package:photobooking/data/spots/spot_shape_tiles.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';

/// `SpotRepository` over the booking-be API: hot, directory, spot and posts at
/// a spot (#52); schedules, slot offers, residents and the entry event (#54).
/// The lists of a provider, the residents and the entry event are live through
/// their `user:<uid>:spot_schedules`, `user:<uid>:slot_offers`,
/// `spot:<id>:residents` and `spot:<id>:entry_event` topics. Schedule and offer
/// writes refuse with [SpotError] (`day_conflict` with its days and reasons,
/// `schedule_has_bookings` with the counts, `schedule_limit`, `spot_archived`,
/// …) and carry an `Idempotency-Key`. Events at a spot belong to be#56: that
/// read stays empty until then.
class HttpSpotRepository implements SpotRepository {
  HttpSpotRepository(this._api, {this.channel, this.onHotList});
  final ApiClient _api;

  /// Called with the response's `algorithm` (null on a plain list) each time a
  /// hot list is read: the signal sender stamps its impressions with it.
  final void Function(String? algorithm)? onHotList;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  /// The server's cursor for the page after the one ending at that post time.
  final Map<String, String> _nextAfter = {};

  List<SpotEntry> _entries(Object? list) => [
    for (final e in (list is List ? list : const []))
      if (e is Map) ?spotEntryFromMap(e.cast<String, dynamic>()),
  ];

  @override
  Future<List<SpotEntry>> hot(String key, {String? geohash6}) async {
    final json = await _api.get(
      ApiPaths.hotSpots,
      query: {'key': key, 'geohash6': ?geohash6},
    );
    final entries = _entries(json is Map ? json['entries'] : null);
    // A region with no active spot has no ranking: show the national one, as the Firestore adapter does.
    if (entries.isEmpty && key != 'all') return hot('all', geohash6: geohash6);
    final algorithm = json is Map ? json['algorithm'] : null;
    onHotList?.call(algorithm is String ? algorithm : null);
    return entries;
  }

  @override
  Future<List<SpotEntry>> directory() async {
    final json = await _api.get(ApiPaths.spotDirectory);
    return _entries(json is Map ? json['items'] : null);
  }

  @override
  Future<Spot?> spot(String spotId) async {
    if (spotId.isEmpty || spotId.contains('/')) return null;
    try {
      final json = await _api.get(ApiPaths.spot(spotId));
      return json is Map
          ? spotFromMap(spotId, json.cast<String, dynamic>())
          : null;
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Future<List<SpotShape>> shapesInTile(int x, int y) => _guard(
    () => _items(
      ApiPaths.spotShapeTile('$spotShapeZoom', '$x', '$y'),
      spotShapeFromJson,
      'spot shapes',
    ),
  );

  @override
  Future<List<PostSummary>> postsAt(
    String spotId, {
    DateTime? before,
    int limit = 20,
  }) async {
    final after = before == null
        ? null
        : _nextAfter['$spotId|${before.toUtc().toIso8601String()}'];
    final page = postPageFromJson(
      await _api.get(
        ApiPaths.spotPosts(spotId),
        query: {'after': ?after, 'limit': '$limit'},
      ),
    );
    // A `before` the repository did not hand out: keep only the older posts.
    final posts = before != null && after == null
        ? page.posts.where((p) => p.createdAt.isBefore(before)).toList()
        : page.posts;
    final next = page.nextCursor;
    if (next != null && page.posts.isNotEmpty) {
      _nextAfter['$spotId|${page.posts.last.createdAt.toUtc().toIso8601String()}'] =
          next;
    }
    return posts;
  }

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw switch (e.code) {
        ApiException.network => const SpotError(SpotErrorCode.network),
        ApiException.malformed => const SpotError(SpotErrorCode.unknown),
        final code => spotErrorFromCode(
          code,
          field: e.field,
          details: e.rawDetails,
        ),
      };
    }
  }

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  Future<T?> _orNull<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  Future<List<T>> _items<T>(
    String path,
    T Function(Object?) parse,
    String list, {
    Map<String, String>? query,
  }) async => listReported(
    _object(await _api.get(path, query: query))['items'],
    parse,
    list: list,
  );

  @override
  Future<List<SpotSchedule>> openSchedulesAt(String spotId) => _guard(
    () => _items(
      ApiPaths.spotSchedulesAt(spotId),
      spotScheduleFromJson,
      'spot schedules',
      query: {'open': '1'},
    ),
  );

  @override
  Future<List<SlotOffer>> openOffersAt(String spotId) => _guard(
    () => _items(
      ApiPaths.spotSlotOffersAt(spotId),
      slotOfferFromJson,
      'slot offers',
      query: {'open': '1'},
    ),
  );

  @override
  Future<SpotDay?> spotDay(String scheduleId, String day) => _guard(
    () => _orNull(
      () async => spotDayFromJson(
        await _api.get(ApiPaths.spotScheduleDay(scheduleId, day)),
      ),
    ),
  );

  /// A cancelled schedule is returned too (its `open` is false); callers check.
  @override
  Future<SpotSchedule?> schedule(String scheduleId) => _guard(
    () => _orNull(
      () async => spotScheduleFromJson(
        await _api.get(ApiPaths.spotSchedule(scheduleId)),
      ),
    ),
  );

  @override
  Future<SlotOffer?> offer(String offerId) => _guard(
    () => _orNull(
      () async =>
          slotOfferFromJson(await _api.get(ApiPaths.slotOffer(offerId))),
    ),
  );

  /// `listEvents` of one spot (be#56): open or full events from now on, soonest
  /// first; the server leaves entry events out.
  @override
  Future<List<EventSummary>> eventsAt(String spotId, {int limit = 10}) =>
      _guard(
        () async => eventPageFromJson(
          await _api.get(
            ApiPaths.eventsUpcoming,
            query: {'spotId': spotId, 'limit': '$limit'},
          ),
        ).events,
      );

  @override
  Stream<List<Resident>> watchResidents(String spotId) => watchQuery(
    topics: [BookingTopics.spotResidents(spotId)],
    channel: channel,
    fetch: () => _guard(
      () => _items(
        ApiPaths.spotResidents(spotId),
        residentFromJson,
        'spot residents',
      ),
    ),
  );

  /// Null while the spot sells no entry ticket: the API answers `not_found`,
  /// and an event that is neither `open` nor `full` is not on sale.
  @override
  Stream<EntryEvent?> watchEntryEvent(String spotId) => watchQuery(
    topics: [BookingTopics.spotEntryEvent(spotId)],
    channel: channel,
    fetch: () => _guard(() async {
      final e = await _orNull(
        () async => spotEntryEventFromJson(
          await _api.get(ApiPaths.spotEntryEvent(spotId)),
          spotId,
        ),
      );
      return e != null &&
              (e.status == EventStatus.open || e.status == EventStatus.full)
          ? e
          : null;
    }),
  );

  @override
  Stream<List<SpotSchedule>> watchMine(String uid) => watchQuery(
    topics: [BookingTopics.spotSchedules(uid)],
    channel: channel,
    fetch: () => _guard(() async {
      final all = await _items(
        ApiPaths.spotSchedules,
        spotScheduleFromJson,
        'spot schedules',
        query: {'mine': '1'},
      );
      return [
        for (final s in all)
          if (s.open) s,
      ];
    }),
  );

  @override
  Stream<List<SlotOffer>> watchMyOffers(String uid) => watchQuery(
    topics: [BookingTopics.slotOffers(uid)],
    channel: channel,
    fetch: () => _guard(() async {
      final all = await _items(
        ApiPaths.slotOffers,
        slotOfferFromJson,
        'slot offers',
        query: {'mine': '1'},
      );
      return [
        for (final o in all)
          if (o.open) o,
      ];
    }),
  );

  @override
  Future<({String scheduleId, List<String> addedDays})> saveSchedule(
    SpotScheduleInput input,
  ) => _guard(() async {
    final res = _object(
      await _api.post(
        ApiPaths.spotSchedules,
        input.toCallable().cast<String, Object?>(),
        idempotencyKey: newUlid(),
      ),
    );
    final id = res['scheduleId'];
    final added = res['addedDays'];
    if (id is! String || added is! List) {
      throw const ApiException(200, ApiException.malformed);
    }
    return (
      scheduleId: id,
      addedDays: [
        for (final d in added)
          d is String
              ? d
              : throw const ApiException(200, ApiException.malformed),
      ],
    );
  });

  @override
  Future<void> cancelSchedule(String scheduleId) =>
      _guard(() => _api.delete(ApiPaths.spotSchedule(scheduleId)));

  @override
  Future<String> saveOffer(SlotOfferInput input) => _guard(() async {
    final res = _object(
      await _api.post(
        ApiPaths.slotOffers,
        input.toCallable().cast<String, Object?>(),
        idempotencyKey: newUlid(),
      ),
    );
    final id = res['offerId'];
    if (id is! String) throw const ApiException(200, ApiException.malformed);
    return id;
  });

  @override
  Future<void> closeOffer(String offerId) =>
      _guard(() => _api.post(ApiPaths.slotOfferClose(offerId), const {}));
}
