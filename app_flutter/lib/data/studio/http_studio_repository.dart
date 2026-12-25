// lib/data/studio/http_studio_repository.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/studio/studio_repository.dart';

/// `StudioRepository` over the booking-be API (#54). Relations and the quota
/// are live through `user:<uid>:studio_relations` and `…:studio_quota`; a
/// refusal leaves as a [StudioError] with the server's code (`studio_full`,
/// `cooldown`, `rate_limited`, …), a dropped connection as `network`, an
/// answer the app cannot read as `invalid_response`. Commands that create a
/// relation carry an `Idempotency-Key`.
class HttpStudioRepository implements StudioRepository {
  HttpStudioRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw StudioError(
        e.code == ApiException.malformed ? 'invalid_response' : e.code,
      );
    }
  }

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  Stream<List<StudioRelation>> _relations(String as, String uid) => watchQuery(
    topics: [BookingTopics.studioRelations(uid)],
    channel: channel,
    fetch: () => _guard(() async {
      final json = _object(
        await _api.get(ApiPaths.studioRelations, query: {'as': as}),
      );
      return [
        for (final r in listReported(
          json['items'],
          studioRelationFromJson,
          list: 'studio relations',
        ))
          if (r.isOpen) r,
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }),
  );

  @override
  Stream<List<StudioRelation>> watchStudioRelations(String studioId) =>
      _relations('studio', studioId);

  @override
  Stream<List<StudioRelation>> watchMemberRelations(String memberId) =>
      _relations('member', memberId);

  @override
  Stream<StudioQuota> watchQuota(String uid, {required bool studio}) =>
      watchQuery(
        topics: [BookingTopics.studioQuota(uid)],
        channel: channel,
        fetch: () => _guard(
          () async => studioQuotaFromJson(
            await _api.get(ApiPaths.studioQuota),
            studio: studio,
          ),
        ),
      );

  Future<String> _relationId(Future<Object?> Function() call) =>
      _guard(() async {
        final id = _object(await call())['relationId'];
        if (id is! String) {
          throw const ApiException(200, ApiException.malformed);
        }
        return id;
      });

  @override
  Future<String> invite(String memberId) => _relationId(
    () => _api.post(ApiPaths.studioInvites, {
      'memberId': memberId,
    }, idempotencyKey: newUlid()),
  );

  @override
  Future<void> cancelInvite(String relationId) =>
      _guard(() => _api.delete(ApiPaths.studioInvite(relationId)));

  @override
  Future<String> requestToJoin(String studioId) => _relationId(
    () => _api.post(
      ApiPaths.studioJoinRequests(studioId),
      const {},
      idempotencyKey: newUlid(),
    ),
  );

  @override
  Future<void> cancelJoinRequest(String relationId) =>
      _guard(() => _api.delete(ApiPaths.studioJoinRequest(relationId)));

  @override
  Future<void> respondInvite(String relationId, {required bool accept}) =>
      _guard(
        () => _api.post(ApiPaths.studioInviteRespond(relationId), {
          'accept': accept,
        }),
      );

  @override
  Future<void> respondJoinRequest(String relationId, {required bool accept}) =>
      _guard(
        () => _api.post(ApiPaths.studioJoinRequestRespond(relationId), {
          'accept': accept,
        }),
      );

  @override
  Future<void> leave() =>
      _guard(() => _api.post(ApiPaths.studioLeave, const {}));

  @override
  Future<void> remove(String memberId) =>
      _guard(() => _api.delete(ApiPaths.studioMember(memberId)));

  @override
  Future<List<InviteCandidate>> search(String query) => _guard(() async {
    final json = _object(
      await _api.get(ApiPaths.studioCandidates, query: {'q': query}),
    );
    return listReported(
      json['items'],
      inviteCandidateFromJson,
      list: 'invite candidates',
    );
  });

  /// The options come from the studio route; the deadline is the booking's own
  /// `assignDeadline` (the options answer carries none).
  @override
  Future<({DateTime deadline, List<AssignmentOption> options})>
  assignmentOptions(String bookingId) => _guard(() async {
    final res = _object(
      await _api.get(ApiPaths.studioAssignmentOptions(bookingId)),
    );
    final booking = bookingFromJson(
      await _api.get(ApiPaths.booking(bookingId)),
    );
    final deadline = booking.studio?.assignDeadline;
    if (deadline == null) {
      throw const ApiException(200, ApiException.malformed);
    }
    return (
      deadline: deadline,
      options: listReported(
        res['items'],
        assignmentOptionFromJson,
        list: 'assignment options',
      ),
    );
  });
}
