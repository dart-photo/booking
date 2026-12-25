// lib/data/collab/http_collab_repository.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/collab/collab_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/recruit_errors.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/recruit/recruit_post.dart';

/// `CollabRepository` over the booking-be API (#54). Lists follow
/// `user:<uid>:collaborations` and `user:<uid>:collab_jobs`; every write
/// refuses with [RecruitError]. [uid] is the signed-in user (null signed
/// out): ending a collaboration names both parties in the path and the caller
/// is one of them.
class HttpCollabRepository implements CollabRepository {
  HttpCollabRepository(this._api, {required this.uid, this.channel});
  final ApiClient _api;
  final String? uid;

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

  static const _open = {CollabStatus.invited, CollabStatus.active};

  Future<List<Collaboration>> _collaborations(
    String as, {
    String? withId,
  }) async {
    final json = _object(
      await _api.get(
        ApiPaths.collaborations,
        query: {'as': as, 'with': ?withId},
      ),
    );
    return listReported(
      json['items'],
      collaborationFromJson,
      list: 'collaborations',
    );
  }

  /// Invited and active ones, newest activity first, at most [max].
  Future<List<Collaboration>> _openCollaborations(String as, int max) async {
    final all = await _collaborations(as);
    return (all.where((c) => _open.contains(c.status)).toList()..sort(
          (a, b) => (b.activeAt ?? b.expiresAt).compareTo(
            a.activeAt ?? a.expiresAt,
          ),
        ))
        .take(max)
        .toList();
  }

  @override
  Stream<List<Collaboration>> watchAsStudio(String studioId) => watchQuery(
    topics: [BookingTopics.collaborations(studioId)],
    channel: channel,
    fetch: () => _guard(() => _openCollaborations('studio', 60)),
  );

  @override
  Stream<List<Collaboration>> watchAsCollaborator(String uid) => watchQuery(
    topics: [BookingTopics.collaborations(uid)],
    channel: channel,
    fetch: () => _guard(() => _openCollaborations('collaborator', 20)),
  );

  /// The server answers at most this many jobs and has no next page.
  static const _jobsCap = 200;

  Future<List<CollabJob>> _jobs(String as, {String? month}) async {
    final json = _object(
      await _api.get(
        ApiPaths.collabJobs,
        query: {'as': as, 'month': ?month},
      ),
    );
    final items = json['items'];
    if (month != null && items is List && items.length >= _jobsCap) {
      reportRowCap('collab jobs', month, _jobsCap);
    }
    return listReported(items, collabJobFromJson, list: 'collab jobs');
  }

  Stream<List<CollabJob>> _watchJobs(String as, String uid, int limit) =>
      watchQuery(
        topics: [BookingTopics.collabJobs(uid)],
        channel: channel,
        fetch: () => _guard(
          () async =>
              ((await _jobs(as))
                    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt)))
                  .take(limit)
                  .toList(),
        ),
      );

  @override
  Stream<List<CollabJob>> watchJobsAsStudio(String studioId, {int limit = 50}) =>
      _watchJobs('studio', studioId, limit);

  @override
  Stream<List<CollabJob>> watchJobsAsCollaborator(
    String uid, {
    int limit = 50,
  }) => _watchJobs('collaborator', uid, limit);

  @override
  Future<List<Collaboration>> pairsOf(
    String studioId,
    List<String> collaboratorIds,
  ) => _guard(() async {
    final out = <Collaboration>[];
    for (final id in collaboratorIds) {
      out.addAll(await _collaborations('studio', withId: id));
    }
    return out;
  });

  /// The API filters by the month the shoot happens and caps an unfiltered
  /// answer at 200 jobs (latest shoot first), so the pay due in the month is
  /// read through the `month` filter: the pay falls due shortly after the
  /// shoot, in the shoot month or the one after, hence this month and the one
  /// before, cut here by the Vietnam month of `payDueAt`. A month that answers
  /// the cap is reported.
  @override
  Future<List<CollabJob>> jobsDueInMonth(String studioId, int year, int month) =>
      _guard(() async {
        final (from, to) = vnMonthRange(year, month);
        String key(int y, int m) => '$y-${m.toString().padLeft(2, '0')}';
        final before = month == 1 ? key(year - 1, 12) : key(year, month - 1);
        final byId = <String, CollabJob>{};
        for (final m in [before, key(year, month)]) {
          for (final j in await _jobs('studio', month: m)) {
            byId[j.id] = j;
          }
        }
        return [
          for (final j in byId.values)
            if (j.payDueAt case final due?)
              if (!due.isBefore(from) && due.isBefore(to)) j,
        ]..sort((a, b) => a.payDueAt!.compareTo(b.payDueAt!));
      });

  @override
  Future<void> invite(String collaboratorId, {int? defaultFee}) => _guard(
    () => _api.post(ApiPaths.collaborationInvites, {
      'collaboratorId': collaboratorId,
      'defaultFee': ?defaultFee,
    }, idempotencyKey: newUlid()),
  );

  @override
  Future<void> cancelInvite(String collaboratorId) =>
      _guard(() => _api.delete(ApiPaths.collaborationInvite(collaboratorId)));

  @override
  Future<void> respondInvite(
    String studioId, {
    required bool accept,
    required bool acceptTerms,
  }) => _guard(
    () => _api.post(ApiPaths.collaborationRespond(studioId), {
      'accept': accept,
      'acceptTerms': acceptTerms,
    }),
  );

  @override
  Future<void> end({String? studioId, String? collaboratorId}) => _guard(() {
    final me = uid;
    if (me == null && (studioId == null || collaboratorId == null)) {
      throw const RecruitError(RecruitErrorCode.permissionDenied);
    }
    return _api.post(
      ApiPaths.collaborationEnd(studioId ?? me!, collaboratorId ?? me!),
      const {},
    );
  });

  @override
  Future<void> setDefaultFee(String collaboratorId, int? fee) => _guard(
    () => _api.put(ApiPaths.collaborationFee(collaboratorId), {
      'defaultFee': fee,
    }),
  );

  @override
  Future<OfferStatus> respondOffer(String bookingId, {required bool accept}) =>
      _guard(() async {
        final res = _object(
          await _api.post(ApiPaths.collabJobOfferResponse(bookingId), {
            'accept': accept,
          }),
        );
        final status = OfferStatus.fromCode(res['offerStatus']);
        if (status == null) {
          throw const ApiException(200, ApiException.malformed);
        }
        return status;
      });

  @override
  Future<void> reportPaid(
    String bookingId,
    String collaboratorId, {
    required DateTime paidOn,
    required CollabPayMethod method,
  }) => _guard(
    () => _api.post(ApiPaths.collabJobPaidReport(bookingId), {
      'collaboratorId': collaboratorId,
      'paidOn': dayKeyOf(paidOn),
      'method': method.code,
    }),
  );

  @override
  Future<void> confirmPay(String bookingId, {required bool received}) =>
      _guard(
        () => _api.post(ApiPaths.collabJobPayConfirmation(bookingId), {
          'received': received,
        }),
      );

  @override
  Future<String> openChat({String? studioId, String? collaboratorId}) =>
      _guard(() async {
        final res = _object(
          await _api.post(
            ApiPaths.collaborationChat,
            collabPartyPayload(
              studioId: studioId,
              collaboratorId: collaboratorId,
            ),
          ),
        );
        final id = res['chatId'];
        if (id is! String) {
          throw const ApiException(200, ApiException.malformed);
        }
        return id;
      });
}
