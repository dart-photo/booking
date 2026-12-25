// test/data/collab/http_collab_repository_test.dart
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/data/collab/collab_repository.dart';
import 'package:photobooking/data/collab/http_collab_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/recruit/recruit_post.dart';

import '../http/mock_api.dart';
import '../http/studio_cluster_samples.dart';

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  HttpCollabRepository make(MockApi mock, {String uid = 'cuc'}) =>
      HttpCollabRepository(mock.api(), uid: uid, channel: channel);
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('watchAsStudio keeps invited and active, newest first, and follows user:<uid>:collaborations', () async {
    var round = 0;
    final mock = MockApi({
      'GET /v1/collaborations': (r) {
        round++;
        expect(r.url.queryParameters['as'], 'studio');
        return (
          200,
          {
            'items': [
              collaborationJson(id: 'a', status: 'ended'),
              collaborationJson(
                id: 'b',
                extra: {'activeAt': '2026-11-01T00:00:00.000Z'},
              ),
              collaborationJson(
                id: 'c',
                status: 'invited',
                extra: {'activeAt': null, 'expiresAt': '2026-12-30T00:00:00.000Z'},
              ),
              if (round > 1) collaborationJson(id: 'd'),
            ],
          },
        );
      },
    });
    final seen = <List<String>>[];
    final sub = make(mock)
        .watchAsStudio('cuc')
        .listen((l) => seen.add([for (final c in l) c.id]));
    await settle();
    expect(seen.single, ['c', 'b']);
    expect(channel.listenersFor('user:cuc:collaborations'), 1);
    channel.emit(
      const ChangeEvent(topic: 'user:cuc:collaborations', kind: 'changed'),
    );
    await settle();
    expect(seen.last.length, 3);
    await sub.cancel();
  });

  test('watchAsCollaborator reads as=collaborator and takes 20', () async {
    final mock = MockApi({
      'GET /v1/collaborations': (r) {
        expect(r.url.queryParameters['as'], 'collaborator');
        return (
          200,
          {
            'items': [
              for (var i = 0; i < 25; i++) collaborationJson(id: 'c$i'),
            ],
          },
        );
      },
    });
    expect((await make(mock).watchAsCollaborator('dung').first).length, 20);
  });

  test('watchJobsAsStudio lists as=studio, last changed first, limited', () async {
    final mock = MockApi({
      'GET /v1/collab-jobs': (r) {
        expect(r.url.queryParameters['as'], 'studio');
        return (
          200,
          {
            'items': [
              collabJobJson(bookingId: 'old'),
              collabJobJson(
                bookingId: 'new',
                extra: {'offerAt': '2026-12-02T03:00:00.000Z'},
              ),
              collabJobJson(bookingId: 'x', offerStatus: 'wat'),
            ],
          },
        );
      },
    });
    final jobs = await make(mock).watchJobsAsStudio('cuc', limit: 1).first;
    expect(jobs.map((j) => j.bookingId), ['new']);
    expect(channel.listenersFor('user:cuc:collab_jobs'), 0);
  });

  test('pairsOf asks per collaborator with the with filter, whatever the status', () async {
    final mock = MockApi({
      'GET /v1/collaborations': (r) {
        final w = r.url.queryParameters['with'];
        return (
          200,
          {
            'items': [
              if (w == 'dung')
                collaborationJson(status: 'ended', extra: {'endedAt': '2026-12-01T00:00:00.000Z'}),
            ],
          },
        );
      },
    });
    final pairs = await make(mock).pairsOf('cuc', ['dung', 'zed']);
    expect(pairs.single.collaboratorId, 'dung');
    expect(pairs.single.status, CollabStatus.ended);
    expect(mock.requests.map((r) => r.url.queryParameters['with']), ['dung', 'zed']);
  });

  test('jobsDueInMonth asks the month and the month before, never all, and cuts by the Vietnam due month', () async {
    final mock = MockApi({
      'GET /v1/collab-jobs': (r) {
        final month = r.url.queryParameters['month'];
        expect(r.url.queryParameters['as'], 'studio');
        return (
          200,
          {
            'items': [
              if (month == '2026-12') ...[
                collabJobJson(bookingId: 'dec2', pay: {'dueAt': '2026-12-20T03:00:00.000Z'}),
                collabJobJson(bookingId: 'dec1', pay: {'dueAt': '2026-12-05T03:00:00.000Z'}),
                collabJobJson(bookingId: 'none'),
              ],
              if (month == '2026-11') ...[
                collabJobJson(bookingId: 'nov', pay: {'dueAt': '2026-11-30T16:59:00.000Z'}),
                collabJobJson(bookingId: 'edge', pay: {'dueAt': '2026-11-30T17:00:00.000Z'}),
              ],
              // a studio with many other months: nothing is sent without the filter
              if (month == null)
                for (var i = 0; i < 200; i++) collabJobJson(bookingId: 'other$i'),
            ],
          },
        );
      },
    });
    final jobs = await make(mock).jobsDueInMonth('cuc', 2026, 12);
    expect(jobs.map((j) => j.bookingId), ['edge', 'dec1', 'dec2']);
    expect(
      mock.requests.map((r) => r.url.queryParameters['month']).toSet(),
      {'2026-11', '2026-12'},
    );
  });

  test('jobsDueInMonth for January also asks December of the year before', () async {
    final mock = MockApi({
      'GET /v1/collab-jobs': (_) => (200, {'items': <Object?>[]}),
    });
    await make(mock).jobsDueInMonth('cuc', 2027, 1);
    expect(
      mock.requests.map((r) => r.url.queryParameters['month']).toSet(),
      {'2026-12', '2027-01'},
    );
  });

  test('a month answered with exactly the server cap is reported, not silent', () async {
    final logs = <String>[];
    final saved = debugPrint;
    debugPrint = (m, {wrapWidth}) => logs.add(m ?? '');
    addTearDown(() => debugPrint = saved);
    final mock = MockApi({
      'GET /v1/collab-jobs': (r) => (
        200,
        {
          'items': [
            if (r.url.queryParameters['month'] == '2026-11')
              for (var i = 0; i < 200; i++)
                collabJobJson(bookingId: 'b$i', pay: {'dueAt': '2026-12-05T03:00:00.000Z'}),
          ],
        },
      ),
    });
    final jobs = await make(mock).jobsDueInMonth('cuc', 2026, 12);
    expect(jobs.length, 200);
    expect(logs.where((l) => l.contains('collab jobs') && l.contains('200')), hasLength(1));
    expect(logs.single, contains('2026-11'));
  });

  test('invite sends the fee with an Idempotency-Key; cancel, fee, chat and end call their routes', () async {
    final mock = MockApi({
      'POST /v1/collaborations/invites': (r) {
        expect(r.headers['idempotency-key'], isNotEmpty);
        expect(jsonDecode(r.body), {'collaboratorId': 'dung', 'defaultFee': 600000});
        return (201, {'collaborationId': 'cuc_dung'});
      },
      'DELETE /v1/collaborations/invites/dung': (_) => (204, null),
      'PUT /v1/collaborations/dung/default-fee': (r) {
        expect(jsonDecode(r.body), {'defaultFee': null});
        return (204, null);
      },
      'POST /v1/collaborations/chat': (r) {
        expect(jsonDecode(r.body), {'collaboratorId': 'dung'});
        return (200, {'chatId': 'collab_cuc_dung'});
      },
      'POST /v1/collaborations/cuc/dung/end': (_) => (204, null),
    });
    final repo = make(mock);
    await repo.invite('dung', defaultFee: 600000);
    await repo.cancelInvite('dung');
    await repo.setDefaultFee('dung', null);
    expect(await repo.openChat(collaboratorId: 'dung'), 'collab_cuc_dung');
    await repo.end(collaboratorId: 'dung');
    expect(mock.calls.length, 5);
  });

  test('a collaborator ends with her own uid as the collaborator', () async {
    final mock = MockApi({
      'POST /v1/collaborations/cuc/dung/end': (_) => (204, null),
    });
    await make(mock, uid: 'dung').end(studioId: 'cuc');
    expect(mock.calls, ['POST /v1/collaborations/cuc/dung/end']);
  });

  test('respondInvite sends accept and acceptTerms', () async {
    final mock = MockApi({
      'POST /v1/collaborations/cuc/respond': (r) {
        expect(jsonDecode(r.body), {'accept': true, 'acceptTerms': true});
        return (200, {'status': 'active'});
      },
    });
    await make(mock, uid: 'dung').respondInvite('cuc', accept: true, acceptTerms: true);
  });

  test('respondOffer returns the offer status of the answer', () async {
    final mock = MockApi({
      'POST /v1/collab-jobs/b1/offer-response': (r) {
        expect(jsonDecode(r.body), {'accept': true});
        return (200, {'offerStatus': 'accepted'});
      },
      'POST /v1/collab-jobs/b2/offer-response': (_) =>
          (200, {'offerStatus': 'declined'}),
    });
    final repo = make(mock, uid: 'dung');
    expect(await repo.respondOffer('b1', accept: true), OfferStatus.accepted);
    expect(await repo.respondOffer('b2', accept: false), OfferStatus.declined);
  });

  test('reportPaid sends the Vietnam date and method; confirmPay sends received', () async {
    final mock = MockApi({
      'POST /v1/collab-jobs/b1/paid-report': (r) {
        expect(jsonDecode(r.body), {
          'collaboratorId': 'dung',
          'paidOn': '2026-12-11',
          'method': 'cash',
        });
        return (204, null);
      },
      'POST /v1/collab-jobs/b1/pay-confirmation': (r) {
        expect(jsonDecode(r.body), {'received': false});
        return (200, {'payStatus': 'disputed'});
      },
    });
    final repo = make(mock);
    await repo.reportPaid(
      'b1',
      'dung',
      paidOn: DateTime.utc(2026, 12, 11),
      method: CollabPayMethod.cash,
    );
    await repo.confirmPay('b1', received: false);
    expect(mock.calls.length, 2);
  });

  test('limit_exceeded and rate_limited become RecruitError codes, with the field', () async {
    Future<RecruitError> failWith(MockApi mock) async {
      try {
        await make(mock).invite('dung');
      } on RecruitError catch (e) {
        return e;
      }
      throw StateError('no error');
    }

    final limit = MockApi({
      'POST /v1/collaborations/invites': (_) => (
        429,
        {...apiError('limit_exceeded'), 'details': {'field': 'collaboratorId'}},
      ),
    });
    final e = await failWith(limit);
    expect(e.code, RecruitErrorCode.limitExceeded);
    expect(e.field, 'collaboratorId');
    final rate = MockApi({
      'POST /v1/collaborations/invites': (_) => (429, apiError('rate_limited')),
    });
    expect((await failWith(rate)).code, RecruitErrorCode.rateLimited);
    final down = MockApi({
      'POST /v1/collaborations/invites': (_) => throw http.ClientException('x'),
    });
    expect((await failWith(down)).code, RecruitErrorCode.network);
    final future = MockApi({
      'POST /v1/collaborations/invites': (_) => (409, apiError('a_future_code')),
    });
    expect((await failWith(future)).code, RecruitErrorCode.unknown);
  });
}
