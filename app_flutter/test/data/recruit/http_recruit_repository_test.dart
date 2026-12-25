// test/data/recruit/http_recruit_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/recruit/http_recruit_repository.dart';
import 'package:photobooking/data/recruit/recruit_repository.dart';

import '../http/mock_api.dart';
import '../http/studio_cluster_samples.dart';

final _now = DateTime.utc(2026, 12, 3, 5);

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  HttpRecruitRepository make(MockApi mock) =>
      HttpRecruitRepository(mock.api(), channel: channel, clock: () => _now);
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  const draft = RecruitDraft(
    kind: RecruitKind.collaborator,
    title: 'Tuyển CTV',
    specialties: ['wedding'],
    areas: ['hcm'],
    frequency: RecruitFrequency.weekly,
    fee: PerShootFee(800000),
    requirements: 'Có máy',
  );

  test('list sends the filter, status open and the cursor, and returns the next cursor', () async {
    final mock = MockApi({
      'GET /v1/recruit-posts': (r) {
        expect(r.url.queryParameters, {
          'kind': 'collaborator',
          'area': 'hcm',
          'specialty': 'wedding',
          'status': 'open',
          'after': 'cur1',
          'limit': '10',
        });
        return (
          200,
          {
            'items': [recruitPostJson(), {'id': 'broken'}],
            'next': 'cur2',
          },
        );
      },
    });
    final page = await make(mock).list(
      const RecruitFilter(
        kind: RecruitKind.collaborator,
        area: 'hcm',
        specialty: 'wedding',
      ),
      after: 'cur1',
      limit: 10,
    );
    expect(page.items.single.id, 'p1');
    expect(page.next, 'cur2');
  });

  test('list with a studio filter sends studioId; the last page has no cursor', () async {
    final mock = MockApi({
      'GET /v1/recruit-posts': (r) {
        expect(r.url.queryParameters['studioId'], 'cuc');
        return (200, {'items': <Object?>[], 'next': null});
      },
    });
    final page = await make(mock).list(const RecruitFilter(studioId: 'cuc'));
    expect(page.next, isNull);
    expect(page.items, isEmpty);
  });

  test('get returns null for not_found and for permission_denied (unknown id)', () async {
    final mock = MockApi({
      'GET /v1/recruit-posts/p1': (_) => (200, recruitPostJson()),
      'GET /v1/recruit-posts/hidden': (_) => (403, apiError('permission_denied')),
    });
    final repo = make(mock);
    expect((await repo.get('p1'))?.title, 'Tuyển CTV chụp cưới');
    expect(await repo.get('gone'), isNull);
    expect(await repo.get('hidden'), isNull);
  });

  test('openCountOf asks for the count of open posts of the studio', () async {
    final mock = MockApi({
      'GET /v1/recruit-posts': (r) {
        expect(r.url.queryParameters, {
          'studioId': 'cuc',
          'status': 'open',
          'count': '1',
        });
        return (200, {'items': <Object?>[], 'next': null, 'count': 2});
      },
    });
    expect(await make(mock).openCountOf('cuc'), 2);
  });

  test('watchStudioPosts merges open, closed and expired posts newest first and follows user:<uid>:recruit_posts', () async {
    var round = 0;
    final mock = MockApi({
      'GET /v1/recruit-posts': (r) {
        final status = r.url.queryParameters['status'];
        expect(r.url.queryParameters['studioId'], 'cuc');
        if (status == 'open') round++;
        return (
          200,
          {
            'items': [
              if (status == 'closed')
                recruitPostJson(
                  id: 'p1',
                  status: 'closed',
                  extra: {'createdAt': '2026-11-01T00:00:00.000Z'},
                ),
              if (status == 'open' && round > 1) recruitPostJson(id: 'p2'),
            ],
            'next': null,
          },
        );
      },
    });
    final seen = <List<String>>[];
    final sub = make(mock)
        .watchStudioPosts('cuc')
        .listen((l) => seen.add([for (final p in l) p.id]));
    await settle();
    expect(channel.listenersFor('user:cuc:recruit_posts'), 1);
    channel.emit(const ChangeEvent(topic: 'user:cuc:recruit_posts', kind: 'changed'));
    await settle();
    expect(seen, [
      ['p1'],
      ['p2', 'p1'],
    ]);
    await sub.cancel();
  });

  test('applicantsOf keeps applied applications, newest first', () async {
    final mock = MockApi({
      'GET /v1/recruit-posts/p1/applications': (_) => (
        200,
        {
          'items': [
            recruitApplicationJson(extra: {'id': 'p1_a', 'applicantId': 'a', 'createdAt': '2026-12-01T00:00:00.000Z'}),
            recruitApplicationJson(extra: {'id': 'p1_b', 'applicantId': 'b', 'createdAt': '2026-12-02T00:00:00.000Z'}),
            recruitApplicationJson(status: 'withdrawn'),
          ],
          'next': null,
        },
      ),
    });
    final l = await make(mock).applicantsOf('cuc', 'p1');
    expect(l.map((a) => a.applicantId), ['b', 'a']);
  });

  test('watchMyApplication follows recruit_application:<post>_<uid>; not_found is null', () async {
    var has = false;
    final mock = MockApi({
      'GET /v1/recruit-posts/p1/applications/me': (_) =>
          has ? (200, recruitApplicationJson()) : (404, apiError('not_found')),
    });
    final seen = <String?>[];
    final sub = make(mock)
        .watchMyApplication('p1', 'hoa')
        .listen((a) => seen.add(a?.id));
    await settle();
    expect(seen, [null]);
    expect(channel.listenersFor('recruit_application:p1_hoa'), 1);
    has = true;
    channel.emit(const ChangeEvent(topic: 'recruit_application:p1_hoa', kind: 'changed'));
    await settle();
    expect(seen, [null, 'p1_hoa']);
    await sub.cancel();
  });

  test('watchCounters and watchMyProviderFacts read their routes', () async {
    final mock = MockApi({
      'GET /v1/recruit/counters': (_) => (200, recruitCountersJson()),
      'GET /v1/recruit/provider-facts': (_) => (200, providerFactsJson()),
    });
    final repo = make(mock);
    final c = await repo.watchCounters('cuc').first;
    expect(c.postActionsLeft(_now), 3);
    expect(channel.listenersFor('user:cuc:recruit_counters'), 0);
    final f = await repo.watchMyProviderFacts('cuc').first;
    expect(f?.isStudio, isTrue);
    final none = MockApi({
      'GET /v1/recruit/provider-facts': (_) => (404, apiError('not_found')),
    });
    expect(await make(none).watchMyProviderFacts('x').first, isNull);
  });

  test('create posts the draft with an Idempotency-Key and returns the post id', () async {
    final mock = MockApi({
      'POST /v1/recruit-posts': (r) {
        expect(r.headers['idempotency-key'], isNotEmpty);
        expect(jsonDecode(r.body), {
          'kind': 'collaborator',
          'title': 'Tuyển CTV',
          'specialties': ['wedding'],
          'areas': ['hcm'],
          'frequency': 'weekly',
          'feeHint': {'type': 'per_shoot', 'amount': 800000},
          'requirements': 'Có máy',
        });
        return (201, {'postId': 'p9'});
      },
    });
    expect(await make(mock).create(draft), 'p9');
  });

  test('update patches the draft without kind and without postId in the body', () async {
    final mock = MockApi({
      'PATCH /v1/recruit-posts/p1': (r) {
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        expect(body.containsKey('kind'), isFalse);
        expect(body.containsKey('postId'), isFalse);
        expect(body['title'], 'Tuyển CTV');
        return (204, null);
      },
    });
    await make(mock).update('p1', draft);
  });

  test('close, renew, apply, withdraw and respond', () async {
    final mock = MockApi({
      'POST /v1/recruit-posts/p1/close': (_) => (204, null),
      'POST /v1/recruit-posts/p1/renew': (_) =>
          (200, {'expiresAt': '2027-01-30T03:00:00.000Z'}),
      'POST /v1/recruit-posts/p1/applications': (r) {
        expect(r.headers['idempotency-key'], isNotEmpty);
        expect(jsonDecode(r.body), {
          'message': 'Em ứng tuyển',
          'samplePostIds': ['s1'],
          'acceptTerms': true,
        });
        return (201, {'applicationId': 'p1_hoa'});
      },
      'DELETE /v1/recruit-posts/p1/applications/me': (_) => (204, null),
      'POST /v1/recruit-posts/p1/applications/hoa/respond': (r) {
        expect(jsonDecode(r.body), {'accept': true});
        return (200, {'status': 'accepted'});
      },
    });
    final repo = make(mock);
    await repo.close('p1');
    expect(await repo.renew('p1'), DateTime.utc(2027, 1, 30, 3));
    await repo.apply('p1', message: 'Em ứng tuyển', samplePostIds: ['s1'], acceptTerms: true);
    await repo.withdraw('p1');
    await repo.respond('p1', 'hoa', accept: true);
    expect(mock.calls.length, 5);
  });

  test('limit_exceeded (3 open posts) and rate_limited map to RecruitError', () async {
    for (final (code, expected) in [
      ('limit_exceeded', RecruitErrorCode.limitExceeded),
      ('rate_limited', RecruitErrorCode.rateLimited),
      ('recruit_blocked', RecruitErrorCode.recruitBlocked),
      ('not_accepting_orders', RecruitErrorCode.notAcceptingOrders),
    ]) {
      final mock = MockApi({
        'POST /v1/recruit-posts': (_) => (
          409,
          {...apiError(code), 'details': {'field': 'title.contact'}},
        ),
      });
      try {
        await make(mock).create(draft);
        fail('no error');
      } on RecruitError catch (e) {
        expect(e.code, expected);
        expect(e.isContact, isTrue);
      }
    }
  });
}
