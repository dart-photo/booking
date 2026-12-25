// test/data/jobs/http_job_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/core/payments.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/jobs/http_job_repository.dart';
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/job_draft.dart';
import 'package:photobooking/data/jobs/job_repository.dart';
import 'package:photobooking/data/jobs/job_rules.dart';
import 'package:photobooking/data/jobs/quote.dart';
import 'package:photobooking/data/jobs/quote_draft.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';

import '../events/openapi_schema_check.dart';
import '../http/mock_api.dart';
import 'job_wire_fixtures.dart';

/// Hands every upload back as a ready file.
class _FileIdUploader implements MediaUploader {
  final paths = <String>[];
  final purposes = <ImagePurpose>[];
  String? fileId = 'f9';
  Object? failure;

  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    paths.add(storagePath);
    purposes.add(purpose);
    if (failure != null) throw failure!;
    yield const UploadEvent.progress(0.5);
    yield UploadEvent.done(
      UploadedMedia(
        url: 'https://cdn.test/$storagePath',
        storagePath: storagePath,
        fileId: fileId,
      ),
    );
  }

  final deleted = <String>[];
  Object? deleteFailure;

  @override
  Future<void> delete(String storagePath) async {
    deleted.add(storagePath);
    if (deleteFailure != null) throw deleteFailure!;
  }
}

Map<String, Object?> _page(List<Object?> items, [String? next]) => {
  'items': items,
  'next': next,
};

Map<String, Object?> _checkout() => {
  'paymentId': 'pay1',
  'method': 'momo',
  'amount': 1800000,
  'expiresAt': '2026-12-08T04:15:00.000Z',
  'transferCode': 'PB ABC123',
  'attempt': 1,
  'payUrl': 'https://pay.test/x',
};

void main() {
  late FakeRealtimeChannel channel;
  late _FileIdUploader uploader;
  final contract = OpenApiSchemaCheck();
  var n = 0;

  setUp(() {
    channel = FakeRealtimeChannel();
    uploader = _FileIdUploader();
  });

  HttpJobRepository make(MockApi mock, {String? uid = 'u1'}) =>
      HttpJobRepository(
        api: mock.api(),
        uid: uid,
        mediaUploader: uploader,
        channel: channel,
        newKey: () => 'key${n++}',
      );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  Map<String, Object?> bodyOf(MockApi mock, int i) =>
      jsonDecode(mock.requests[i].body) as Map<String, Object?>;

  /// An API that answers [statuses] in turn (then 200 with [ok]) and records
  /// each request's Idempotency-Key.
  ApiClient statusApi(
    List<(int, String)> statuses,
    List<String?> keys,
    Object ok,
  ) {
    var i = 0;
    return ApiClient(
      baseUrl: Uri.parse('http://api.test'),
      tokens: const StaticIdTokenSource('t0'),
      client: MockClient((request) async {
        keys.add(request.headers['idempotency-key']);
        if (i < statuses.length) {
          final (status, code) = statuses[i++];
          return jsonResponse(status, apiError(code));
        }
        return jsonResponse(200, ok);
      }),
    );
  }

  group('watchers', () {
    Future<void> watchesTopic<T>({
      required String topic,
      required String route,
      required Object Function(int call) body,
      required Stream<T> Function(HttpJobRepository) watch,
      required void Function(List<T> seen) check,
      String? uid = 'u1',
    }) async {
      var calls = 0;
      final mock = MockApi({
        route: (_) => (200, body(++calls)),
      });
      final seen = <T>[];
      final sub = watch(make(mock, uid: uid)).listen(seen.add);
      await settle();
      expect(seen, hasLength(1), reason: 'emits first');
      expect(channel.listenersFor(topic), 1);
      channel.emit(ChangeEvent(topic: topic, kind: 'changed'));
      await settle();
      expect(seen, hasLength(2), reason: 'refetches on the topic');
      channel.emit(ChangeEvent(topic: topic, kind: 'reconnected'));
      await settle();
      expect(seen, hasLength(3), reason: 'and again after a reconnect');
      expect(calls, 3);
      check(seen);
      await sub.cancel();
      expect(channel.listenersFor(topic), 0);
    }

    test('watchMyJobs on user:<uid>:jobs', () {
      return watchesTopic<List<Job>>(
        topic: 'user:u1:jobs',
        route: 'GET /v1/me/jobs',
        body: (c) => _page([wireJob(id: 'j$c')]),
        watch: (r) => r.watchMyJobs(),
        check: (seen) => expect(seen.last.single.id, 'j3'),
      );
    });

    test('watchJob on job:<id>', () {
      return watchesTopic<Job?>(
        topic: 'job:job1',
        route: 'GET /v1/jobs/job1',
        body: (_) => wireJob(),
        watch: (r) => r.watchJob('job1'),
        check: (seen) => expect(seen.last?.id, 'job1'),
      );
    });

    test('watchQuotes on job:<id>:quotes', () {
      return watchesTopic<List<Quote>>(
        topic: 'job:job1:quotes',
        route: 'GET /v1/jobs/job1/quotes',
        body: (_) => _page([wireQuote()]),
        watch: (r) => r.watchQuotes('job1'),
        check: (seen) => expect(seen.last.single.id, 'ph1'),
      );
    });

    test('watchMyQuote on user:<uid>:quotes', () {
      return watchesTopic<Quote?>(
        topic: 'user:u1:quotes',
        route: 'GET /v1/jobs/job1/quotes/me',
        body: (_) => wireQuote(),
        watch: (r) => r.watchMyQuote('job1'),
        check: (seen) => expect(seen.last?.photographerId, 'ph1'),
      );
    });

    test('watchMyQuotes on user:<uid>:quotes', () {
      return watchesTopic<List<Quote>>(
        topic: 'user:u1:quotes',
        route: 'GET /v1/me/quotes',
        body: (_) => _page([wireQuote(), wireQuote(photographerId: 'ph2')]),
        watch: (r) => r.watchMyQuotes(),
        check: (seen) => expect(seen.last, hasLength(2)),
      );
    });

    test('watchUnseenInviteCount on user:<uid>:job_invites (an underscore)', () {
      return watchesTopic<int>(
        topic: 'user:u1:job_invites',
        route: 'GET /v1/me/job-invites/unseen-count',
        body: (c) => {'count': c},
        watch: (r) => r.watchUnseenInviteCount(),
        check: (seen) => expect(seen, [1, 2, 3]),
      );
    });

    test('a watcher with no signed-in user is empty and never calls', () async {
      final mock = MockApi();
      final repo = make(mock, uid: null);
      expect(await repo.watchMyJobs().first, isEmpty);
      expect(await repo.watchMyQuotes().first, isEmpty);
      expect(await repo.watchMyQuote('job1').first, isNull);
      expect(await repo.watchUnseenInviteCount().first, 0);
      expect(mock.requests, isEmpty);
    });

    test('watchJob and watchMyQuote read a missing or denied row as null', () async {
      for (final (status, code) in const [
        (404, 'not_found'),
        (403, 'permission_denied'),
      ]) {
        final mock = MockApi({
          'GET /v1/jobs/job1': (_) => (status, apiError(code)),
          'GET /v1/jobs/job1/quotes/me': (_) => (status, apiError(code)),
        });
        expect(await make(mock).watchJob('job1').first, isNull);
        expect(await make(mock).watchMyQuote('job1').first, isNull);
      }
    });

    test('getJob and myQuote read once; not_found is null', () async {
      final mock = MockApi({
        'GET /v1/jobs/job1': (_) => (200, wireJob()),
        'GET /v1/jobs/job1/quotes/me': (_) => (404, apiError('not_found')),
      });
      final repo = make(mock);
      expect((await repo.getJob('job1'))?.id, 'job1');
      expect(await repo.myQuote('job1'), isNull);
    });

    test('a list follows next, 100 rows a page, and stops at the end', () async {
      final queries = <Map<String, String>>[];
      final mock = MockApi({
        'GET /v1/me/jobs': (r) {
          queries.add(r.url.queryParameters);
          return switch (r.url.queryParameters['after']) {
            null => (200, _page([wireJob(id: 'a')], 'c1')),
            'c1' => (200, _page([wireJob(id: 'b')], 'c2')),
            _ => (200, _page([wireJob(id: 'c')])),
          };
        },
      });
      final jobs = await make(mock).watchMyJobs(limit: 300).first;
      expect(jobs.map((j) => j.id), ['a', 'b', 'c']);
      expect(queries.map((q) => q['limit']), everyElement('100'));
      expect(queries.map((q) => q['after']), [null, 'c1', 'c2']);
    });

    test('a list stops once it holds the limit it was asked for', () async {
      final mock = MockApi({
        'GET /v1/me/jobs': (_) => (
          200,
          _page([for (var i = 0; i < 100; i++) wireJob(id: 'j$i')], 'more'),
        ),
      });
      final jobs = await make(mock).watchMyJobs().first;
      expect(jobs, hasLength(20));
      expect(mock.requests, hasLength(1));
    });

    test('a row that cannot be read is left out of its list', () async {
      final mock = MockApi({
        'GET /v1/jobs/job1/quotes': (_) => (
          200,
          _page([wireQuote(), {'jobId': 'job1'}]),
        ),
      });
      final quotes = await make(mock).watchQuotes('job1').first;
      expect(quotes.map((q) => q.id), ['ph1']);
    });

    test('invitedIds lists the invited photographers', () async {
      final mock = MockApi({
        'GET /v1/jobs/job1/invites': (_) => (
          200,
          _page([
            {
              'jobId': 'job1',
              'photographerId': 'ph1',
              'customerId': 'cus1',
              'fit': 70,
              'jobStatus': 'open',
              'createdAt': '2026-12-07T02:00:00.000Z',
              'seenAt': null,
            },
          ]),
        ),
      });
      expect(await make(mock).invitedIds('job1'), ['ph1']);
    });
  });

  group('openJobs', () {
    Map<String, Object?> item(String id, {bool locked = false}) => {
      'job': wireJob(id: id),
      'fit': 80,
      'invited': false,
      'locked': locked,
      'myQuote': null,
    };

    test('a 403 permission_denied (not accepting orders, be#19) is JobError(permission_denied)', () async {
      final mock = MockApi({
        'GET /v1/jobs': (_) => (403, apiError('permission_denied')),
      });
      await expectLater(
        make(mock).openJobs(const OpenJobsFilter()),
        throwsA(const JobError('permission_denied')),
      );
    });

    test('keeps paging until next is null and never stops at an empty page', () async {
      final queries = <Map<String, String>>[];
      final mock = MockApi({
        'GET /v1/jobs': (r) {
          queries.add(r.url.queryParameters);
          return switch (r.url.queryParameters['after']) {
            null => (200, _page(<Object?>[], 'c1')),
            'c1' => (200, _page([item('a')], 'c2')),
            'c2' => (200, _page(<Object?>[], 'c3')),
            _ => (200, _page([item('b', locked: true)])),
          };
        },
      });
      final items = await make(mock).openJobs(const OpenJobsFilter());
      expect(items.map((i) => i.job.id), ['a', 'b']);
      expect(items.last.locked, isTrue);
      expect(queries.map((q) => q['after']), [null, 'c1', 'c2', 'c3']);
      expect(queries.map((q) => q['limit']), everyElement('100'));
    });

    test('sends the filter as the query', () async {
      final mock = MockApi({'GET /v1/jobs': (_) => (200, _page(<Object?>[]))});
      final repo = make(mock);
      await repo.openJobs(const OpenJobsFilter());
      await repo.openJobs(
        const OpenJobsFilter(
          mode: OpenJobsMode.near,
          specialtyId: 'portrait',
          budgetOnly: true,
        ),
      );
      final plain = mock.requests[0].url.queryParameters;
      expect(plain['mode'], 'fit');
      expect(plain.containsKey('specialtyId'), isFalse);
      expect(plain.containsKey('budgetOnly'), isFalse);
      final near = mock.requests[1].url.queryParameters;
      expect(near['mode'], 'near');
      expect(near['specialtyId'], 'portrait');
      expect(near['budgetOnly'], 'true');
    });

    test('a next cursor that repeats ends the read instead of looping', () async {
      final mock = MockApi({
        'GET /v1/jobs': (_) => (200, _page([item('a')], 'same')),
      });
      final items = await make(mock).openJobs(const OpenJobsFilter());
      expect(mock.requests, hasLength(2));
      expect(items, isNotEmpty);
    });

    test('with no signed-in user it is empty', () async {
      final mock = MockApi();
      expect(await make(mock, uid: null).openJobs(const OpenJobsFilter()), isEmpty);
      expect(mock.requests, isEmpty);
    });
  });

  group('customer commands', () {
    const draft = JobDraft(
      specialtyId: 'portrait',
      title: 'Chụp ảnh chân dung ở Hoàn Kiếm',
      description: 'Mô tả',
      references: [JobReference(url: 'https://cdn.test/f1.jpg', path: 'f1')],
      schedule: JobSchedule(
        kind: ScheduleKind.fixed,
        day: '2026-12-20',
        start: '08:00',
        end: '10:00',
        durationMinutes: 120,
      ),
      area: JobDraftArea(
        areaId: 'hn',
        name: 'Hoàn Kiếm, Hà Nội',
        lat: 21.0285,
        lng: 105.8542,
      ),
    );

    test('createJob returns jobId and matched, with an Idempotency-Key and file ids', () async {
      final mock = MockApi({
        'POST /v1/jobs': (_) => (201, {'jobId': 'job9', 'matched': 7}),
      });
      final out = await make(mock).createJob(draft);
      expect(out, (jobId: 'job9', matched: 7));
      expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
      expect(contract.validate('JobInput', bodyOf(mock, 0)), isEmpty);
      expect(bodyOf(mock, 0)['referenceFileIds'], ['f1']);
    });

    test('updateJob patches the job with file ids and no deadline', () async {
      final mock = MockApi({
        'PATCH /v1/jobs/job1': (_) => (200, {'jobId': 'job1'}),
      });
      await make(mock).updateJob('job1', draft);
      expect(contract.validate('JobInput', bodyOf(mock, 0)), isEmpty);
      expect(bodyOf(mock, 0)['referenceFileIds'], ['f1']);
      expect(bodyOf(mock, 0).containsKey('deadlineDays'), isFalse);
    });

    test('extendJob returns the new deadline', () async {
      final mock = MockApi({
        'POST /v1/jobs/job1/extend': (_) => (
          200,
          {'quoteDeadline': '2026-12-17T03:00:00.000Z'},
        ),
      });
      expect(
        await make(mock).extendJob('job1'),
        DateTime.utc(2026, 12, 17, 3),
      );
    });

    test('closeJob, invite and declineQuote call their endpoints', () async {
      final mock = MockApi({
        'POST /v1/jobs/job1/close': (_) => (200, <String, Object?>{}),
        'POST /v1/jobs/job1/invites': (_) => (200, {'invited': ['a']}),
        'POST /v1/jobs/job1/quotes/ph1/decline': (_) =>
            (200, <String, Object?>{}),
      });
      final repo = make(mock);
      await repo.closeJob('job1');
      expect(await repo.invite('job1', ['a', 'b']), ['a']);
      await repo.declineQuote('job1', 'ph1', reason: 'Quá cao');
      expect(bodyOf(mock, 1), {'photographerIds': ['a', 'b']});
      expect(bodyOf(mock, 2), {'reason': 'Quá cao'});
    });

    test('acceptQuote returns bookingId and checkout and sends an Idempotency-Key', () async {
      final mock = MockApi({
        'POST /v1/jobs/job1/quotes/ph1/accept': (_) => (
          201,
          {
            'bookingId': 'bk1',
            'paymentId': 'pay1',
            'checkout': _checkout(),
          },
        ),
      });
      final out = await make(mock).acceptQuote(
        jobId: 'job1',
        photographerId: 'ph1',
        placeName: 'Công viên Tao Đàn',
        method: PayMethod.momo,
      );
      expect(out.bookingId, 'bk1');
      expect(out.checkout.paymentId, 'pay1');
      expect(out.checkout.method, PayMethod.momo);
      expect(out.checkout.amount, 1800000);
      expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
      expect(contract.validate('AcceptQuoteRequest', bodyOf(mock, 0)), isEmpty);
      expect(
        contract.validate('AcceptQuoteResult', {
          'bookingId': 'bk1',
          'paymentId': 'pay1',
          'checkout': _checkout(),
        }),
        isEmpty,
      );
    });

    test('acceptQuote reuses its Idempotency-Key on retry, a new accept gets a fresh one', () async {
      final keys = <String?>[];
      var down = true;
      final repo = HttpJobRepository(
        api: ApiClient(
          baseUrl: Uri.parse('http://api.test'),
          tokens: const StaticIdTokenSource('t0'),
          client: MockClient((request) async {
            keys.add(request.headers['idempotency-key']);
            if (down) throw http.ClientException('offline');
            return jsonResponse(201, {
              'bookingId': 'bk1',
              'paymentId': 'pay1',
              'checkout': _checkout(),
            });
          }),
        ),
        uid: 'u1',
        mediaUploader: uploader,
        channel: channel,
        newKey: () => 'k${n++}',
      );
      Future<Object?> accept() => repo.acceptQuote(
        jobId: 'job1',
        photographerId: 'ph1',
        placeName: 'Tao Đàn',
        method: PayMethod.momo,
      );
      await expectLater(accept(), throwsA(const JobError('network')));
      down = false;
      await accept();
      expect(keys, hasLength(2));
      expect(keys[0], isNotEmpty);
      expect(keys[0], keys[1]);
      await accept();
      expect(keys[2], isNot(keys[0]));
    });

    for (final (status, code) in const [
      (409, 'conflict'),
      (500, 'unknown'),
      (503, 'unavailable'),
    ]) {
      test('acceptQuote retried after $status $code reuses the same key', () async {
        final keys = <String?>[];
        final ok = {'bookingId': 'bk1', 'paymentId': 'p', 'checkout': _checkout()};
        final repo = HttpJobRepository(
          api: statusApi([(status, code)], keys, ok),
          uid: 'u1',
          mediaUploader: uploader,
          channel: channel,
          newKey: () => 'k${n++}',
        );
        Future<Object?> accept() => repo.acceptQuote(
          jobId: 'job1',
          photographerId: 'ph1',
          placeName: 'x',
          method: PayMethod.bankQr,
        );
        await expectLater(accept(), throwsA(isA<JobError>()));
        await accept();
        expect(keys[0], isNotEmpty);
        expect(keys[0], keys[1]);
        await accept();
        expect(keys[2], isNot(keys[0]));
      });
    }

    test('acceptQuote after a definitive 4xx answer gets a fresh key', () async {
      final keys = <String?>[];
      final ok = {'bookingId': 'bk1', 'paymentId': 'p', 'checkout': _checkout()};
      final repo = HttpJobRepository(
        api: statusApi([(409, 'not_eligible')], keys, ok),
        uid: 'u1',
        mediaUploader: uploader,
        channel: channel,
        newKey: () => 'k${n++}',
      );
      Future<Object?> accept() => repo.acceptQuote(
        jobId: 'job1',
        photographerId: 'ph1',
        placeName: 'x',
        method: PayMethod.bankQr,
      );
      await expectLater(accept(), throwsA(const JobError('not_eligible')));
      await accept();
      expect(keys[1], isNot(keys[0]));
    });

    test('createJob reuses its key on a retry after a timeout', () async {
      final keys = <String?>[];
      final repo = HttpJobRepository(
        api: statusApi([(503, 'unavailable')], keys, {'jobId': 'j', 'matched': 0}),
        uid: 'u1',
        mediaUploader: uploader,
        channel: channel,
        newKey: () => 'k${n++}',
      );
      await expectLater(repo.createJob(draft), throwsA(isA<JobError>()));
      await repo.createJob(draft);
      expect(keys[0], keys[1]);
    });

    test('an accept with no checkout is an unknown error, not a half answer', () async {
      final mock = MockApi({
        'POST /v1/jobs/job1/quotes/ph1/accept': (_) =>
            (201, {'bookingId': 'bk1'}),
      });
      await expectLater(
        make(mock).acceptQuote(
          jobId: 'job1',
          photographerId: 'ph1',
          placeName: 'x',
          method: PayMethod.momo,
        ),
        throwsA(const JobError('unknown')),
      );
    });
  });

  group('photographer commands', () {
    test('submitQuote returns fit and puts the contract body', () async {
      final mock = MockApi({
        'PUT /v1/jobs/job1/quotes/me': (_) =>
            (200, {'status': 'submitted', 'fit': 82}),
      });
      final out = await make(mock).submitQuote(
        const QuoteDraft(
          jobId: 'job1',
          price: 1800000,
          message: 'Mình chụp tự nhiên, giao ảnh trong một tuần.',
        ),
      );
      expect(out, (fit: 82));
      expect(contract.validate('SubmitQuoteRequest', bodyOf(mock, 0)), isEmpty);
    });

    test('withdrawQuote and openInquiry', () async {
      final mock = MockApi({
        'POST /v1/jobs/job1/quotes/me/withdraw': (_) =>
            (200, <String, Object?>{}),
        'POST /v1/jobs/job1/inquiries': (_) => (200, {'chatId': 'chat1'}),
      });
      final repo = make(mock);
      await repo.withdrawQuote('job1');
      expect(await repo.openInquiry('job1', photographerId: 'ph1'), 'chat1');
      expect(bodyOf(mock, 1), {'photographerId': 'ph1'});
      expect(await repo.openInquiry('job1'), 'chat1');
      expect(bodyOf(mock, 2), isEmpty);
    });

    test('markQuotesSeen, markInviteSeen and recordView call the POST endpoints', () async {
      final mock = MockApi({
        'POST /v1/jobs/job1/quotes-seen': (_) => (200, <String, Object?>{}),
        'POST /v1/jobs/job1/invites/me/seen': (_) =>
            (200, <String, Object?>{}),
        'POST /v1/jobs/job1/views': (_) => (200, <String, Object?>{}),
      });
      final repo = make(mock);
      await repo.markQuotesSeen('job1');
      await repo.markInviteSeen('job1');
      await repo.recordView('job1');
      expect(mock.calls, [
        'POST /v1/jobs/job1/quotes-seen',
        'POST /v1/jobs/job1/invites/me/seen',
        'POST /v1/jobs/job1/views',
      ]);
    });

    for (final code in const ['conflict', 'not_eligible']) {
      test('markQuotesSeen, markInviteSeen and recordView swallow $code', () async {
        final mock = MockApi({
          'POST /v1/jobs/job1/quotes-seen': (_) => (409, apiError(code)),
          'POST /v1/jobs/job1/invites/me/seen': (_) => (409, apiError(code)),
          'POST /v1/jobs/job1/views': (_) => (409, apiError(code)),
        });
        final repo = make(mock);
        await repo.markQuotesSeen('job1');
        await repo.markInviteSeen('job1');
        await repo.recordView('job1');
        expect(mock.requests, hasLength(3));
      });
    }

    test('the best-effort writes also leave a network or denied answer unraised', () async {
      final mock = MockApi({
        'POST /v1/jobs/job1/views': (_) => (403, apiError('permission_denied')),
      });
      await make(mock).recordView('job1');
      await make(mock).markInviteSeen('missing');
    });
  });

  group('uploadReference', () {
    const image = PickedImage(path: '/tmp/a.jpg', name: 'a.jpg');

    test('returns a reference carrying the file id, uploaded as a share', () async {
      final ref = await make(MockApi()).uploadReference(image, draftId: 'd1');
      expect(ref.path, 'f9');
      expect(ref.url, startsWith('https://cdn.test/'));
      expect(ref.url, contains('jobRefs/u1/d1/'));
      expect(uploader.purposes, [ImagePurpose.share]);
    });

    test('a file that has no id is an upload failure', () async {
      uploader.fileId = null;
      await expectLater(
        make(MockApi()).uploadReference(image, draftId: 'd1'),
        throwsA(const JobError('upload_failed')),
      );
    });

    test('an uploader failure is an upload failure; a signed-out user is denied', () async {
      uploader.failure = StateError('boom');
      await expectLater(
        make(MockApi()).uploadReference(image, draftId: 'd1'),
        throwsA(const JobError('upload_failed')),
      );
      await expectLater(
        make(MockApi(), uid: null).uploadReference(image, draftId: 'd1'),
        throwsA(const JobError('permission_denied')),
      );
    });

    test('deleteReference deletes the file named by the reference path', () async {
      final mock = MockApi();
      await make(mock).deleteReference(
        const JobReference(url: 'https://cdn.test/x.jpg', path: 'f9'),
      );
      expect(uploader.deleted, ['f9']);
      expect(mock.requests, isEmpty); // the uploader makes the call, not the repository
    });

    test('deleteReference ignores a file that is gone or still in use', () async {
      for (final code in ['not_found', 'conflict']) {
        uploader.deleteFailure = ApiException(code == 'conflict' ? 409 : 404, code);
        await make(MockApi()).deleteReference(
          const JobReference(url: 'https://cdn.test/x.jpg', path: 'f9'),
        );
      }
      expect(uploader.deleted, ['f9', 'f9']);
    });

    test('deleteReference reports any other failure as a JobError', () async {
      uploader.deleteFailure = const ApiException(500, 'internal');
      await expectLater(
        make(MockApi()).deleteReference(
          const JobReference(url: 'https://cdn.test/x.jpg', path: 'f9'),
        ),
        throwsA(const JobError('internal')),
      );
      uploader.deleteFailure = const ApiException(0, ApiException.network);
      await expectLater(
        make(MockApi()).deleteReference(
          const JobReference(url: 'https://cdn.test/x.jpg', path: 'f9'),
        ),
        throwsA(const JobError('network')),
      );
    });
  });

  group('errors', () {
    Future<void> expectError(
      MockApi mock,
      Future<Object?> Function(HttpJobRepository) call,
      JobError expected,
    ) => expectLater(call(make(mock)), throwsA(expected));

    test('the server code and field become the JobError', () async {
      final mock = MockApi({
        'POST /v1/jobs': (_) => (
          400,
          {
            'code': 'invalid_argument',
            'message': 'x',
            'requestId': 'r',
            'details': {'field': 'quoteDeadline'},
          },
        ),
        'POST /v1/jobs/job1/close': (_) => (409, apiError('conflict')),
        'PUT /v1/jobs/job1/quotes/me': (_) => (409, apiError('deadline_passed')),
      });
      await expectError(
        mock,
        (r) => r.createJob(
          const JobDraft(
            specialtyId: 'p',
            title: 't',
            description: '',
            schedule: JobSchedule(kind: ScheduleKind.fixed, durationMinutes: 60),
            area: JobDraftArea(areaId: '', name: 'n', lat: 0, lng: 0),
          ),
        ),
        const JobError('invalid_argument', field: 'quoteDeadline'),
      );
      await expectError(mock, (r) => r.closeJob('job1'), const JobError('conflict'));
      await expectError(
        mock,
        (r) => r.submitQuote(
          const QuoteDraft(jobId: 'job1', price: 1, message: 'm'),
        ),
        const JobError('deadline_passed'),
      );
    });

    test('a transport failure is network, a malformed answer unknown, 401 permission_denied', () async {
      final offline = HttpJobRepository(
        api: ApiClient(
          baseUrl: Uri.parse('http://api.test'),
          tokens: const StaticIdTokenSource('t0'),
          client: MockClient((_) async => throw http.ClientException('x')),
        ),
        uid: 'u1',
        mediaUploader: uploader,
        channel: channel,
      );
      await expectLater(offline.closeJob('job1'), throwsA(const JobError('network')));
      final malformed = MockApi({
        'POST /v1/jobs/job1/extend': (_) => (200, {'nope': 1}),
        'PUT /v1/jobs/job1/quotes/me': (_) => (200, {'status': 'submitted'}),
        'POST /v1/jobs/job1/inquiries': (_) => (200, <String, Object?>{}),
      });
      await expectError(malformed, (r) => r.extendJob('job1'), const JobError('unknown'));
      await expectError(
        malformed,
        (r) => r.submitQuote(const QuoteDraft(jobId: 'job1', price: 1, message: 'm')),
        const JobError('unknown'),
      );
      await expectError(malformed, (r) => r.openInquiry('job1'), const JobError('unknown'));
      final unauth = MockApi({
        'POST /v1/jobs/job1/close': (_) => (401, apiError('unauthenticated')),
      });
      await expectError(
        unauth,
        (r) => r.closeJob('job1'),
        const JobError('permission_denied'),
      );
    });

    test('a failing watcher emits the JobError on its stream', () async {
      final mock = MockApi({
        'GET /v1/me/jobs': (_) => (500, apiError('internal')),
      });
      await expectLater(
        make(mock).watchMyJobs(),
        emitsError(const JobError('internal')),
      );
    });
  });
}
