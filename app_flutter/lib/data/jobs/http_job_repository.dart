// lib/data/jobs/http_job_repository.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io' show SocketException;

import 'package:photobooking/core/payments.dart';
import 'package:photobooking/core/ulid.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/job_draft.dart';
import 'package:photobooking/data/jobs/job_repository.dart';
import 'package:photobooking/data/jobs/job_rules.dart';
import 'package:photobooking/data/jobs/job_topics.dart';
import 'package:photobooking/data/jobs/job_wire.dart';
import 'package:photobooking/data/jobs/quote.dart';
import 'package:photobooking/data/jobs/quote_draft.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/media/upload_rejected.dart';

/// `JobRepository` over the booking-be API (#57): a job, a list or a quote
/// lives on the topics of [JobTopics]; an event says "something changed" and
/// the read is fetched again. Failures leave as [JobError] with the server's
/// `code` (and `field`), `network` for a transport failure, `unknown` for an
/// answer that is not the contract's.
///
/// A reference photo is a file id both ways: [uploadReference] uploads a
/// `share` file and returns a [JobReference] whose `path` is that file id (and
/// `url` the upload's); `createJob` and `updateJob` send the ids as
/// `referenceFileIds`. [deleteReference] deletes the file on the server
/// (a file still attached to a saved job is refused and kept; the server deletes
/// it when `updateJob` drops the reference).
class HttpJobRepository implements JobRepository {
  HttpJobRepository({
    required this.api,
    required this.uid,
    required this.mediaUploader,
    this.channel,
    String Function()? newKey,
  }) : _newKey = newKey ?? newUlid;

  final ApiClient api;

  /// The signed-in user; null while signed out (own-data streams are empty).
  final String? uid;
  final MediaUploader mediaUploader;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;
  final String Function() _newKey;

  /// Idempotency keys of actions not yet answered 2xx: the same action (same
  /// path and body) sent again reuses its key, so the server replays instead
  /// of running twice. Dropped on success or a definitive 4xx answer.
  final Map<String, String> _pendingKeys = {};

  /// Pages a paged read follows at most (100 rows each); an open-jobs filter
  /// can leave many pages empty, so the cap is generous.
  static const _pageCap = 100;

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw switch (e.code) {
        ApiException.network => const JobError('network'),
        ApiException.malformed => const JobError('unknown'),
        ApiException.unauthenticated => const JobError('permission_denied'),
        final code => JobError(code, field: e.field),
      };
    } on JobError {
      rethrow;
    } on UploadRejected {
      rethrow; // be#84: the screen explains the refusal
    } on TimeoutException {
      throw const JobError('network');
    } on SocketException {
      throw const JobError('network');
    } on Object {
      throw const JobError('unknown');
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

  /// An answer that is not a JSON object is not the contract's.
  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic> ? json : throw const JobError('unknown');

  /// The rows of a paged list, following `next` in pages of 100 until it is
  /// null, or until [max] rows are in hand. A page may be empty with a `next`
  /// behind it (the server filters after it reads), so only `next` ends the
  /// read; a cursor seen twice ends it too.
  Future<List<T>> _all<T>(
    String path,
    T Function(Object?) parse, {
    Map<String, String> query = const {},
    int? max,
  }) async {
    final out = <T>[];
    final seen = <String>{};
    String? after;
    var pages = 0;
    do {
      final page = _object(
        await api.get(
          path,
          query: {...query, 'limit': '100', 'after': ?after},
        ),
      );
      pages++;
      out.addAll(listReported(page['items'], parse, list: path));
      if (max != null && out.length >= max) return out.take(max).toList();
      final next = page['next'];
      after = next is String && next.isNotEmpty && seen.add(next) ? next : null;
      if (after != null && pages >= _pageCap) {
        reportPageCap(path, pages);
        after = null;
      }
    } while (after != null);
    return out;
  }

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

  static bool _validId(String id) => id.isNotEmpty && !id.contains('/');

  Future<Job?> _job(String jobId) async {
    final json = await _orNull(() => api.get(ApiPaths.job(jobId)));
    return json == null ? null : jobFromJson(json);
  }

  Future<Quote?> _myQuote(String jobId) async {
    final json = await _orNull(() => api.get(ApiPaths.jobMyQuote(jobId)));
    return json == null ? null : quoteFromJson(json);
  }

  // ---- reads ---------------------------------------------------------------

  @override
  Stream<List<Job>> watchMyJobs({int limit = 20}) {
    final me = uid;
    if (me == null) return Stream.value(const []);
    return _watch(
      [JobTopics.userJobs(me)],
      () => _all(ApiPaths.myJobs, jobFromJson, max: limit),
    );
  }

  @override
  Stream<Job?> watchJob(String jobId) {
    if (!_validId(jobId)) return Stream.value(null);
    return _watch([JobTopics.job(jobId)], () => _job(jobId));
  }

  @override
  Future<Job?> getJob(String jobId) {
    if (!_validId(jobId)) return Future.value(null);
    return _guard(() => _job(jobId));
  }

  @override
  Stream<List<Quote>> watchQuotes(String jobId, {int limit = 50}) {
    if (!_validId(jobId)) return Stream.value(const []);
    return _watch(
      [JobTopics.quotes(jobId)],
      () => _all(ApiPaths.jobQuotes(jobId), quoteFromJson, max: limit),
    );
  }

  @override
  Future<List<String>> invitedIds(String jobId) => _guard(() async {
    final invites = await _all(ApiPaths.jobInvites(jobId), jobInviteFromJson);
    return [for (final i in invites) i.photographerId];
  });

  @override
  Future<List<OpenJobItem>> openJobs(OpenJobsFilter filter) {
    if (uid == null) return Future.value(const []);
    return _guard(
      () => _all(
        ApiPaths.jobs,
        openJobItemFromJson,
        query: {
          'mode': filter.mode.name,
          if (filter.specialtyId != null && filter.specialtyId!.isNotEmpty)
            'specialtyId': filter.specialtyId!,
          if (filter.budgetOnly) 'budgetOnly': 'true',
        },
      ),
    );
  }

  @override
  Future<Quote?> myQuote(String jobId) {
    if (uid == null || !_validId(jobId)) return Future.value(null);
    return _guard(() => _myQuote(jobId));
  }

  @override
  Stream<Quote?> watchMyQuote(String jobId) {
    final me = uid;
    if (me == null || !_validId(jobId)) return Stream.value(null);
    return _watch([JobTopics.userQuotes(me)], () => _myQuote(jobId));
  }

  @override
  Stream<List<Quote>> watchMyQuotes({int limit = 30}) {
    final me = uid;
    if (me == null) return Stream.value(const []);
    return _watch(
      [JobTopics.userQuotes(me)],
      () => _all(ApiPaths.myQuotes, quoteFromJson, max: limit),
    );
  }

  @override
  Stream<int> watchUnseenInviteCount() {
    final me = uid;
    if (me == null) return Stream.value(0);
    return _watch([JobTopics.userJobInvites(me)], () async {
      final count = _object(await api.get(ApiPaths.unseenJobInviteCount))['count'];
      if (count is! num) throw const ApiException(200, ApiException.malformed);
      return count.toInt();
    });
  }

  // ---- references ----------------------------------------------------------

  @override
  Future<JobReference> uploadReference(
    PickedImage image, {
    required String draftId,
  }) => _guard(() async {
    final me = uid;
    if (me == null) throw const JobError('permission_denied');
    final UploadedMedia media;
    try {
      final done = await mediaUploader
          .upload(
            image,
            storagePath: 'jobRefs/$me/$draftId/${newUlid()}.jpg',
            purpose: ImagePurpose.share,
          )
          .lastWhere((e) => e.isDone);
      media = done.media!;
    } on ApiException {
      rethrow;
    } on UploadRejected {
      rethrow;
    } on TimeoutException {
      rethrow;
    } on SocketException {
      rethrow;
    } on Object {
      throw const JobError('upload_failed');
    }
    final fileId = media.fileId;
    if (fileId == null || fileId.isEmpty) throw const JobError('upload_failed');
    return JobReference(url: media.url, path: fileId);
  });

  /// Deletes the uploaded file of a reference the customer removed (the path is
  /// the file id). Plan ruling 12 was wrong: `platform.sweepFiles` only removes
  /// files that are not ready, so a `ready` reference nobody deletes would stay
  /// on the server. A file that is already gone (`not_found`) or is still in use
  /// by a saved job (`conflict`: the server saves the job first and removes the
  /// files the job dropped itself) is left alone, not an error.
  @override
  Future<void> deleteReference(JobReference ref) async {
    try {
      await _guard(() => mediaUploader.delete(ref.path));
    } on JobError catch (e) {
      if (e.code == 'not_found' || e.code == 'conflict') return;
      rethrow;
    }
  }

  // ---- customer commands -----------------------------------------------------

  @override
  Future<({String jobId, int matched})> createJob(JobDraft draft) async {
    final r = _object(
      await _keyedPost(ApiPaths.jobs, jobBody(draft, create: true)),
    );
    final id = r['jobId'];
    if (id is! String || id.isEmpty) throw const JobError('unknown');
    return (jobId: id, matched: (r['matched'] as num?)?.toInt() ?? 0);
  }

  @override
  Future<void> updateJob(String jobId, JobDraft draft) async {
    await _guard(
      () => api.patch(ApiPaths.job(jobId), jobBody(draft, create: false)),
    );
  }

  @override
  Future<DateTime> extendJob(String jobId) async {
    final r = _object(
      await _guard(() => api.post(ApiPaths.jobExtend(jobId), const {})),
    );
    final raw = r['quoteDeadline'];
    final at = raw is String ? DateTime.tryParse(raw)?.toUtc() : null;
    if (at == null) throw const JobError('unknown');
    return at;
  }

  @override
  Future<void> closeJob(String jobId) async {
    await _guard(() => api.post(ApiPaths.jobClose(jobId), const {}));
  }

  @override
  Future<List<String>> invite(
    String jobId,
    List<String> photographerIds,
  ) async {
    final r = _object(
      await _guard(
        () => api.post(ApiPaths.jobInvites(jobId), {
          'photographerIds': photographerIds,
        }),
      ),
    );
    final invited = r['invited'];
    return [if (invited is List) ...invited.whereType<String>()];
  }

  @override
  Future<void> declineQuote(
    String jobId,
    String photographerId, {
    String? reason,
  }) async {
    await _guard(
      () => api.post(ApiPaths.jobQuoteDecline(jobId, photographerId), {
        'reason': ?reason,
      }),
    );
  }

  /// Money: one booking draft and one payment per key. Two accepts racing on a
  /// job leave the later one's checkout in place, and each answers its own.
  @override
  Future<({String bookingId, BookingCheckout checkout})> acceptQuote({
    required String jobId,
    required String photographerId,
    required String placeName,
    String? note,
    required PayMethod method,
  }) async {
    final r = await _keyedPost(
      ApiPaths.jobQuoteAccept(jobId, photographerId),
      acceptQuoteBody(placeName: placeName, note: note, method: method),
    );
    try {
      return acceptQuoteResultFromJson(r);
    } on ApiException {
      throw const JobError('unknown');
    }
  }

  // ---- seen and viewed (best effort) -----------------------------------------

  /// A write the screen fires and forgets: the customer reading quotes, an
  /// invited photographer opening a job, a view. A refusal (`not_eligible` or
  /// `conflict` for a job already closed, a denial, no network) is not the
  /// user's concern, as with the Firestore writes it replaces.
  Future<void> _bestEffort(String path) async {
    try {
      await _guard(() => api.post(path, const {}));
    } on JobError {
      // Ignored by design.
    }
  }

  @override
  Future<void> markQuotesSeen(String jobId) async {
    if (uid == null) return;
    await _bestEffort(ApiPaths.jobQuotesSeen(jobId));
  }

  @override
  Future<void> markInviteSeen(String jobId) async {
    if (uid == null) return;
    await _bestEffort(ApiPaths.jobInviteSeen(jobId));
  }

  @override
  Future<void> recordView(String jobId) async {
    if (uid == null) return;
    await _bestEffort(ApiPaths.jobViews(jobId));
  }

  // ---- photographer commands ---------------------------------------------------

  @override
  Future<({int fit})> submitQuote(QuoteDraft draft) async {
    final r = _object(
      await _guard(
        () => api.put(ApiPaths.jobMyQuote(draft.jobId), quoteBody(draft)),
      ),
    );
    final fit = r['fit'];
    if (fit is! num) throw const JobError('unknown');
    return (fit: fit.toInt());
  }

  @override
  Future<void> withdrawQuote(String jobId) async {
    await _guard(() => api.post(ApiPaths.jobMyQuoteWithdraw(jobId), const {}));
  }

  @override
  Future<String> openInquiry(String jobId, {String? photographerId}) async {
    final r = _object(
      await _guard(
        () => api.post(ApiPaths.jobInquiries(jobId), {
          'photographerId': ?photographerId,
        }),
      ),
    );
    final chatId = r['chatId'];
    if (chatId is! String || chatId.isEmpty) throw const JobError('unknown');
    return chatId;
  }
}
