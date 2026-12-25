// lib/data/recruit/http_recruit_repository.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/recruit_errors.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/recruit/recruit_repository.dart';

/// `RecruitRepository` over the booking-be API (#54). The studio's posts, the
/// caller's application, the counters and the provider facts are live through
/// their `user:<uid>:recruit_*` and `recruit_application:<post>_<uid>` topics;
/// the public list is read when asked. Writes refuse with [RecruitError]
/// (`limit_exceeded` for the 3 open posts, `rate_limited` for the daily
/// quotas, …). Commands that create a record carry an `Idempotency-Key`.
class HttpRecruitRepository implements RecruitRepository {
  HttpRecruitRepository(this._api, {this.channel, DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc());
  final ApiClient _api;
  final DateTime Function() _clock;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw recruitErrorOfApi(e);
    }
  }

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  Future<Map<String, dynamic>> _posts(Map<String, String> query) async =>
      _object(await _api.get(ApiPaths.recruitPosts, query: query));

  @override
  Future<RecruitPage> list(
    RecruitFilter filter, {
    Object? after,
    int limit = 20,
  }) => _guard(() async {
    final page = await _posts({
      'kind': ?filter.kind?.code,
      'area': ?filter.area,
      'specialty': ?filter.specialty,
      'studioId': ?filter.studioId,
      'status': 'open',
      'after': ?(after is String ? after : null),
      'limit': '$limit',
    });
    final next = page['next'];
    return RecruitPage(
      items: listReported(
        page['items'],
        recruitPostFromJson,
        list: 'recruit posts',
      ),
      next: next is String ? next : null,
    );
  });

  /// Null for a post that is missing or not readable by the caller: the server
  /// answers an unknown id and a closed post of another studio alike, with
  /// `permission_denied`.
  @override
  Future<RecruitPost?> get(String postId) => _guard(() async {
    try {
      return recruitPostFromJson(await _api.get(ApiPaths.recruitPost(postId)));
    } on ApiException catch (e) {
      if (e.code == 'not_found' || e.code == 'permission_denied') return null;
      rethrow;
    }
  });

  @override
  Future<int> openCountOf(String studioId) => _guard(() async {
    final count = _object(
      await _posts({'studioId': studioId, 'status': 'open', 'count': '1'}),
    )['count'];
    if (count is! int) throw const ApiException(200, ApiException.malformed);
    return count;
  });

  /// The API lists one status per request (open by default), so the three
  /// are read and merged, newest first.
  @override
  Stream<List<RecruitPost>> watchStudioPosts(
    String studioId, {
    int limit = 10,
  }) => watchQuery(
    topics: [BookingTopics.recruitPosts(studioId)],
    channel: channel,
    fetch: () => _guard(() async {
      final all = <RecruitPost>[];
      for (final status in const ['open', 'closed', 'expired']) {
        final page = await _posts({
          'studioId': studioId,
          'status': status,
          'limit': '$limit',
        });
        all.addAll(
          listReported(
            page['items'],
            recruitPostFromJson,
            list: 'recruit posts',
          ),
        );
      }
      return (all..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
          .take(limit)
          .toList();
    }),
  );

  @override
  Future<List<RecruitApplication>> applicantsOf(
    String studioId,
    String postId, {
    int limit = 30,
  }) => _guard(() async {
    final page = _object(
      await _api.get(
        ApiPaths.recruitApplications(postId),
        query: {'limit': '$limit'},
      ),
    );
    return (listReported(
              page['items'],
              recruitApplicationFromJson,
              list: 'recruit applications',
            ).where((a) => a.status == ApplicationStatus.applied).toList()
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt)))
        .take(limit)
        .toList();
  });

  @override
  Stream<RecruitApplication?> watchMyApplication(String postId, String uid) =>
      watchQuery(
        topics: [BookingTopics.recruitApplication(postId, uid)],
        channel: channel,
        fetch: () => _guard(() async {
          try {
            return recruitApplicationFromJson(
              await _api.get(ApiPaths.recruitMyApplication(postId)),
            );
          } on ApiException catch (e) {
            if (e.code == 'not_found') return null;
            rethrow;
          }
        }),
      );

  @override
  Stream<RecruitCounters> watchCounters(String uid) => watchQuery(
    topics: [BookingTopics.recruitCounters(uid)],
    channel: channel,
    fetch: () => _guard(
      () async => recruitCountersFromJson(
        await _api.get(ApiPaths.recruitCounters),
        _clock(),
      ),
    ),
  );

  @override
  Stream<ProviderFacts?> watchMyProviderFacts(String uid) => watchQuery(
    topics: [BookingTopics.recruitFacts(uid)],
    channel: channel,
    fetch: () => _guard(() async {
      try {
        return providerFactsFromJson(
          await _api.get(ApiPaths.recruitProviderFacts),
        );
      } on ApiException catch (e) {
        if (e.code == 'not_found') return null;
        rethrow;
      }
    }),
  );

  @override
  Future<String> create(RecruitDraft d) => _guard(() async {
    final res = _object(
      await _api.post(
        ApiPaths.recruitPosts,
        recruitPostBody(d),
        idempotencyKey: newUlid(),
      ),
    );
    final id = res['postId'];
    if (id is! String) throw const ApiException(200, ApiException.malformed);
    return id;
  });

  @override
  Future<void> update(String postId, RecruitDraft d) => _guard(
    () => _api.patch(
      ApiPaths.recruitPost(postId),
      recruitPostBody(d, update: true),
    ),
  );

  @override
  Future<void> close(String postId) =>
      _guard(() => _api.post(ApiPaths.recruitPostClose(postId), const {}));

  @override
  Future<DateTime> renew(String postId) => _guard(() async {
    final res = _object(
      await _api.post(ApiPaths.recruitPostRenew(postId), const {}),
    );
    final at = DateTime.tryParse('${res['expiresAt']}');
    if (at == null) throw const ApiException(200, ApiException.malformed);
    return at.toUtc();
  });

  @override
  Future<void> apply(
    String postId, {
    required String message,
    required List<String> samplePostIds,
    required bool acceptTerms,
  }) => _guard(
    () => _api.post(ApiPaths.recruitApplications(postId), {
      'message': message,
      'samplePostIds': samplePostIds,
      'acceptTerms': acceptTerms,
    }, idempotencyKey: newUlid()),
  );

  @override
  Future<void> withdraw(String postId) =>
      _guard(() => _api.delete(ApiPaths.recruitMyApplication(postId)));

  @override
  Future<void> respond(
    String postId,
    String applicantId, {
    required bool accept,
  }) => _guard(
    () => _api.post(ApiPaths.recruitApplicationRespond(postId, applicantId), {
      'accept': accept,
    }),
  );
}
