// lib/data/instant/http_instant_repository.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_repository.dart';
import 'package:photobooking/data/instant/instant_topics.dart';
import 'package:photobooking/data/instant/instant_wire.dart';
import 'package:photobooking/data/map/meet.dart';

/// `InstantRepository` over the booking-be API (#57). Every state change is a
/// call; the two position writes are `PUT` calls the server rate-limits (one
/// heartbeat a minute, one track point every 15 s) and refuses with
/// `not_eligible`, which leaves as an error too: the `PresenceTracker` then
/// reads its state again. A request,
/// a track and a user's own instant state live on the topics of
/// [InstantTopics]; an event says "something changed" and the read is fetched
/// again. Failures leave as [InstantError] with the server's `code` (an
/// unknown one passes through and reads as `unknown`), `network` for a
/// transport failure.
class HttpInstantRepository implements InstantRepository {
  HttpInstantRepository({
    required this.api,
    required this.uid,
    this.channel,
    String Function()? newKey,
    DateTime Function()? now,
  }) : _newKey = newKey ?? newUlid,
       _now = now ?? _utcNow;

  static DateTime _utcNow() => DateTime.now().toUtc();

  final ApiClient api;

  /// The signed-in user; null while signed out (own-data streams are empty).
  final String? uid;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;
  final String Function() _newKey;
  final DateTime Function() _now;

  /// Idempotency keys of actions not yet answered 2xx: the same action (same
  /// path and body) sent again reuses its key, so the server replays instead
  /// of running twice. Dropped on success or a definitive 4xx answer.
  final Map<String, String> _pendingKeys = {};

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw InstantError(switch (e.code) {
        ApiException.network => 'network',
        ApiException.malformed => 'unknown',
        ApiException.unauthenticated => 'permission_denied',
        final code => code,
      });
    } on InstantError {
      rethrow;
    } on TimeoutException {
      throw const InstantError('network');
    } on SocketException {
      throw const InstantError('network');
    } on Object {
      throw const InstantError('unknown');
    }
  }

  /// A call that takes an `Idempotency-Key`.
  Future<Object?> _keyedPost(String path, Map<String, Object?> body) {
    final id = '$path\n${jsonEncode(body)}';
    final key = _pendingKeys.putIfAbsent(id, _newKey);
    return _guard(() async {
      try {
        final r = await api.post(path, body, idempotencyKey: key);
        _pendingKeys.remove(id);
        return r;
      } on ApiException catch (e) {
        // The server forgets a key on any non-2xx, so the same action sent
        // again with it is safe; only a definitive 4xx (not `conflict`, which
        // can mean "still running") ends the action.
        final definitive =
            e.status >= 400 && e.status < 500 && e.code != 'conflict';
        if (definitive) _pendingKeys.remove(id);
        rethrow;
      }
    });
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, Object?> body,
  ) async => _object(await _guard(() => api.post(path, body)));

  static Map<String, dynamic> _object(Object? json) =>
      json is Map ? json.cast<String, dynamic>() : const {};

  static Map<String, Object?> _location(InstantLocation l) => {
    'lat': l.lat,
    'lng': l.lng,
    'accuracyM': l.accuracyM,
  };

  Stream<T> _watch<T>(List<String> topics, Future<T> Function() read) =>
      watchQuery(topics: topics, channel: channel, fetch: () => _guard(read));

  /// `null` for a missing or unreadable resource, as a Firestore denial reads.
  static Future<T?> _orNull<T>(Future<T?> Function() read) async {
    try {
      return await read();
    } on ApiException catch (e) {
      if (e.code == 'not_found' || e.code == 'permission_denied') return null;
      rethrow;
    }
  }

  static String? _idOf(Object? json) {
    final id = json is Map ? json['requestId'] : null;
    return id is String && id.isNotEmpty ? id : null;
  }

  // ---- config --------------------------------------------------------------

  @override
  Future<InstantConfig> config() => _guard(
    () async => instantConfigFromJson(await api.get(ApiPaths.instantConfig)),
  );

  // ---- customer --------------------------------------------------------------

  @override
  Future<InstantCreated> createRequest({
    required String packageCode,
    required InstantGenre genre,
    required double lat,
    required double lng,
    required String meetPointName,
    String? note,
  }) async {
    final r = _object(
      await _keyedPost(ApiPaths.instantRequests, {
        'packageCode': packageCode,
        'genre': genre.code,
        'meetPoint': {'lat': lat, 'lng': lng, 'name': meetPointName},
        'note': ?note,
      }),
    );
    final id = r['requestId'];
    if (id is! String || id.isEmpty) throw const InstantError('unknown');
    final discount = r['discountVnd'];
    return (
      requestId: id,
      discountVnd: discount is num ? discount.toInt() : 0,
    );
  }

  @override
  Future<void> nextCandidates(
    String requestId, {
    List<String> skipped = const [],
  }) async {
    await _post(ApiPaths.instantCandidates(requestId), {'skipped': skipped});
  }

  @override
  Future<InstantInviteResult> invite(
    String requestId, {
    required List<String> photographerIds,
    required List<String> skipped,
    required int expectedAmountVnd,
    PayMethod? payMethod,
  }) async {
    final r = await _keyedPost(ApiPaths.instantInvites(requestId), {
      'photographerIds': photographerIds,
      'skipped': skipped,
      'expectedAmountVnd': expectedAmountVnd,
      'payMethod': ?payMethod?.code,
    });
    return instantInviteResultFromWire(r);
  }

  @override
  Future<bool> checkPayment(String requestId) async {
    final r = _object(
      await _keyedPost(ApiPaths.instantPaymentCheck(requestId), const {}),
    );
    return r['paid'] == true;
  }

  @override
  Future<void> confirmComplete(String requestId) async {
    await _keyedPost(ApiPaths.instantComplete(requestId), const {});
  }

  @override
  Future<String?> myActiveRequestId() async {
    if (uid == null) return null;
    return _idOf(
      await _guard(() => api.get(ApiPaths.instantActiveRequest)),
    );
  }

  @override
  Stream<InstantTrack?> watchTrack(String requestId) {
    if (uid == null || !_validId(requestId)) return Stream.value(null);
    return _watch([InstantTopics.track(requestId)], () async {
      final json = await _orNull(
        () => api.get(ApiPaths.instantTrack(requestId)),
      );
      return json == null ? null : instantTrackFromJson(json);
    });
  }

  // ---- both ------------------------------------------------------------------

  static bool _validId(String id) => id.isNotEmpty && !id.contains('/');

  @override
  Stream<MeetPerson?> watchMeetPoint(String requestId) {
    if (uid == null || !_validId(requestId)) return Stream.value(null);
    return _watch(
      [InstantTopics.meet(requestId)],
      () async => meetPersonFromJson(
        await _orNull(() => api.get(ApiPaths.instantMeetPoint(requestId))),
        _now(),
      ),
    );
  }

  @override
  Future<void> shareMeetPoint(String requestId, MeetPerson me) async {
    if (uid == null) throw const InstantError('permission_denied');
    if (!_validId(requestId)) throw const InstantError('invalid_argument');
    await _position(
      () => api.put(ApiPaths.instantMeetPoint(requestId), {
        'lat': me.at.lat,
        'lng': me.at.lng,
        'accuracyM': me.accuracyM,
        'heightM': me.heightM,
        'avatar': me.avatar.name,
      }),
    );
  }

  @override
  Future<void> stopMeetPoint(String requestId) async {
    if (uid == null || !_validId(requestId)) return;
    await _guard(() => api.delete(ApiPaths.instantMeetPoint(requestId)));
  }

  @override
  Stream<InstantRequest?> watchRequest(String requestId) {
    if (uid == null || !_validId(requestId)) return Stream.value(null);
    return _watch([InstantTopics.request(requestId)], () => _request(requestId));
  }

  Future<InstantRequest?> _request(String requestId) async {
    final json = await _orNull(
      () => api.get(ApiPaths.instantRequest(requestId)),
    );
    return json == null ? null : instantRequestFromJson(json);
  }

  @override
  Future<InstantCancelQuote> cancel(
    String requestId, {
    required bool dryRun,
    InstantCancelQuote? expected,
  }) async {
    // A rule this build does not know still goes back as the server sent it,
    // so the server can refuse (`conflict`) a quote that changed.
    final rule = expected?.rule?.code ?? expected?.ruleCode;
    final body = <String, Object?>{
      'dryRun': dryRun,
      if (!dryRun && expected != null && rule != null) ...{
        'expectedRule': rule,
        'expectedRefundVnd': expected.refundVnd,
      },
    };
    final path = ApiPaths.instantCancel(requestId);
    // A quote is never replayed: only the real cancel carries a key.
    final r = dryRun ? await _post(path, body) : _object(await _keyedPost(path, body));
    return instantCancelQuoteFromWire(r);
  }

  @override
  Future<void> tick(String requestId) async {
    await _post(ApiPaths.instantTick(requestId), const {});
  }

  // ---- photographer ------------------------------------------------------------

  @override
  Stream<LiveShutterState?> watchPresence() {
    final me = uid;
    if (me == null) return Stream.value(null);
    return _watch(
      [InstantTopics.user(me)],
      () async =>
          liveShutterStateFromJson(await api.get(ApiPaths.instantPresence)),
    );
  }

  @override
  Future<List<LiveShutterReason>> setLiveShutter({
    required bool online,
    bool dryRun = false,
    InstantLocation? location,
  }) async {
    final r = _object(
      await _guard(
        () => api.put(ApiPaths.instantPresence, {
          'online': online,
          'dryRun': dryRun,
          if (location != null) 'location': _location(location),
        }),
      ),
    );
    final reasons = r['reasons'];
    return [
      if (reasons is List)
        for (final c in reasons)
          LiveShutterReason.fromCode(c is String ? c : null),
    ];
  }

  @override
  Future<void> saveSettings({
    int? acceptPriceListVersion,
    bool? helpReady,
    bool? borderOnly,
  }) async {
    await _guard(
      () => api.put(ApiPaths.instantSettings, {
        'acceptPriceListVersion': ?acceptPriceListVersion,
        'helpReady': ?helpReady,
        'borderOnly': ?borderOnly,
      }),
    );
  }

  /// A meeting-map write: the server's rate limit answers `not_eligible` (too
  /// soon, not en route any more); the sample is skipped.
  Future<void> _position(Future<Object?> Function() write) async {
    try {
      await _guard(write);
    } on InstantError catch (e) {
      if (e.code != 'not_eligible') rethrow;
    }
  }

  @override
  Future<void> heartbeat({
    required double lat,
    required double lng,
    required double accuracyM,
  }) async {
    if (uid == null) throw const InstantError('permission_denied');
    await _guard(
      () => api.put(ApiPaths.instantHeartbeat, {
        'lat': lat,
        'lng': lng,
        'accuracyM': accuracyM,
      }),
    );
  }

  @override
  Stream<List<InstantOffer>> watchPendingOffers() {
    final me = uid;
    if (me == null) return Stream.value(const []);
    return _watch([InstantTopics.user(me)], () async {
      final page = _object(
        await api.get(ApiPaths.instantOffers, query: {'status': 'pending'}),
      );
      final items = page['items'];
      return [
        if (items is List)
          for (final o in items)
            if (instantOfferFromJson(o) case final InstantOffer offer) offer,
      ]..sort((a, b) => a.expiresAt.compareTo(b.expiresAt));
    });
  }

  @override
  Future<String> answerOffer(String offerId, {required bool accept}) async {
    final r = await _post(ApiPaths.instantOfferAnswer(offerId), {
      'accept': accept,
    });
    final id = r['requestId'];
    if (id is! String || id.isEmpty) throw const InstantError('unknown');
    return id;
  }

  @override
  Future<InstantCancelQuote> noShowQuote(String requestId) async {
    final r = await _post(ApiPaths.instantJobActions(requestId), {
      'action': InstantJobAction.noShow.code,
      'dryRun': true,
    });
    return instantCancelQuoteFromWire(r);
  }

  @override
  Future<InstantStatus> updateJob(
    String requestId,
    InstantJobAction action, {
    InstantLocation? location,
    bool force = false,
  }) async {
    final r = await _post(ApiPaths.instantJobActions(requestId), {
      'action': action.code,
      if (location != null) 'location': _location(location),
      if (force) 'force': true,
    });
    final status = r['status'];
    final parsed = InstantStatus.fromCode(status is String ? status : null);
    // A status this build does not know (a newer server): the step was done,
    // but there is nothing to return; the request stream drives the screen.
    if (parsed == null) throw const InstantError('unknown');
    return parsed;
  }

  @override
  Future<void> shareTrack(
    String requestId, {
    required double lat,
    required double lng,
    required double accuracyM,
    double? heading,
  }) async {
    if (uid == null) throw const InstantError('permission_denied');
    if (!_validId(requestId)) throw const InstantError('invalid_argument');
    await _guard(
      () => api.put(ApiPaths.instantTrack(requestId), {
        'lat': lat,
        'lng': lng,
        'accuracyM': accuracyM,
        'heading': heading,
      }),
    );
  }

  @override
  Stream<BookingContactSnapshot?> watchCustomerContact(String requestId) {
    if (uid == null || !_validId(requestId)) return Stream.value(null);
    return _watch([InstantTopics.request(requestId)], () async {
      final json = await _orNull(
        () => api.get(ApiPaths.instantContact(requestId)),
      );
      return json == null ? null : bookingContactFromInstantJson(json);
    });
  }

  @override
  Stream<InstantRequest?> watchMyActiveJob() {
    final me = uid;
    if (me == null) return Stream.value(null);
    return _watch([InstantTopics.user(me)], () async {
      final id = _idOf(await api.get(ApiPaths.instantActiveJob));
      return id == null ? null : _request(id);
    });
  }
}
