// test/data/studio/http_studio_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/studio/http_studio_repository.dart';
import 'package:photobooking/data/studio/studio_repository.dart';

import '../http/mock_api.dart';
import '../http/studio_cluster_samples.dart';

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  HttpStudioRepository make(MockApi mock) =>
      HttpStudioRepository(mock.api(), channel: channel);
  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('watchStudioRelations reads as=studio, keeps open ones and refetches on user:<uid>:studio_relations', () async {
    var round = 0;
    final mock = MockApi({
      'GET /v1/studio/relations': (r) {
        round++;
        expect(r.url.queryParameters['as'], 'studio');
        return (
          200,
          {
            'items': [
              relationJson(id: 'old', status: 'declined'),
              relationJson(id: 'cuc_1'),
              if (round > 1) relationJson(id: 'cuc_2', status: 'active'),
              {'id': 'broken'},
            ],
          },
        );
      },
    });
    final seen = <List<String>>[];
    final sub = make(mock)
        .watchStudioRelations('cuc')
        .listen((l) => seen.add([for (final r in l) r.id]));
    await settle();
    expect(seen.single, ['cuc_1']);
    expect(channel.listenersFor('user:cuc:studio_relations'), 1);
    channel.emit(
      const ChangeEvent(topic: 'user:cuc:studio_relations', kind: 'changed'),
    );
    await settle();
    expect(seen.last.toSet(), {'cuc_1', 'cuc_2'});
    await sub.cancel();
  });

  test('watchMemberRelations reads as=member', () async {
    final mock = MockApi({
      'GET /v1/studio/relations': (r) {
        expect(r.url.queryParameters['as'], 'member');
        return (200, {'items': [relationJson()]});
      },
    });
    final l = await make(mock).watchMemberRelations('an').first;
    expect(l.single.memberId, 'an');
    expect(channel.listenersFor('user:an:studio_relations'), 0);
  });

  test('watchQuota picks the side and follows user:<uid>:studio_quota', () async {
    final mock = MockApi({
      'GET /v1/studio/quota': (_) => (
        200,
        {'dayKey': '2026-12-03', 'studioActionsLeft': 4, 'memberActionsLeft': 1},
      ),
    });
    final repo = make(mock);
    expect((await repo.watchQuota('cuc', studio: true).first).left, 4);
    expect((await repo.watchQuota('an', studio: false).first).left, 1);
  });

  test('invite and requestToJoin send an Idempotency-Key and return the relation id', () async {
    final keys = <String?>[];
    final mock = MockApi({
      'POST /v1/studio/invites': (r) {
        keys.add(r.headers['idempotency-key']);
        expect(jsonDecode(r.body), {'memberId': 'an'});
        return (201, {'relationId': 'cuc_1'});
      },
      'POST /v1/studios/cuc/join-requests': (r) {
        keys.add(r.headers['idempotency-key']);
        expect(r.body, anyOf('', '{}'));
        return (201, {'relationId': 'cuc_2'});
      },
    });
    final repo = make(mock);
    expect(await repo.invite('an'), 'cuc_1');
    expect(await repo.requestToJoin('cuc'), 'cuc_2');
    expect(keys.every((k) => k != null && k.isNotEmpty), isTrue);
  });

  test('cancel, respond, leave and remove call their routes', () async {
    final mock = MockApi({
      'DELETE /v1/studio/invites/cuc_1': (_) => (204, null),
      'DELETE /v1/studio/join-requests/cuc_2': (_) => (204, null),
      'POST /v1/studio/invites/cuc_1/respond': (r) {
        expect(jsonDecode(r.body), {'accept': true});
        return (200, {'status': 'active'});
      },
      'POST /v1/studio/join-requests/cuc_2/respond': (r) {
        expect(jsonDecode(r.body), {'accept': false});
        return (200, {'status': 'declined'});
      },
      'POST /v1/studio/membership/leave': (_) => (204, null),
      'DELETE /v1/studio/members/an': (_) => (204, null),
    });
    final repo = make(mock);
    await repo.cancelInvite('cuc_1');
    await repo.cancelJoinRequest('cuc_2');
    await repo.respondInvite('cuc_1', accept: true);
    await repo.respondJoinRequest('cuc_2', accept: false);
    await repo.leave();
    await repo.remove('an');
    expect(mock.calls.length, 6);
  });

  test('search sends q and reads items, dropping unreadable rows', () async {
    final mock = MockApi({
      'GET /v1/studio/invite-candidates': (r) {
        expect(r.url.queryParameters, {'q': 'An'});
        return (
          200,
          {
            'items': [candidateJson(), {'uid': 'x'}],
          },
        );
      },
    });
    final rows = await make(mock).search('An');
    expect(rows.single.uid, 'an');
  });

  test('assignmentOptions reads the options and the deadline of the booking', () async {
    final mock = MockApi({
      'GET /v1/studio/bookings/b1/assignment-options': (_) => (
        200,
        {'items': [assignmentOptionJson(), assignmentOptionJson(uid: 'bo', state: 'busy')]},
      ),
      'GET /v1/bookings/b1': (_) => (200, studioBookingJson()),
    });
    final res = await make(mock).assignmentOptions('b1');
    expect(res.options.map((o) => o.uid), ['an', 'bo']);
    expect(res.deadline, DateTime.utc(2026, 12, 9, 2));
  });

  test('server codes become StudioError with the code; network and malformed too', () async {
    Future<StudioError> failWith(MockApi mock) async {
      try {
        await make(mock).invite('an');
      } on StudioError catch (e) {
        return e;
      }
      throw StateError('no error');
    }

    for (final code in ['studio_full', 'cooldown', 'rate_limited', 'membership_conflict']) {
      final mock = MockApi({
        'POST /v1/studio/invites': (_) => (409, apiError(code)),
      });
      expect((await failWith(mock)).code, code);
    }
    final down = MockApi({
      'POST /v1/studio/invites': (_) => throw http.ClientException('down'),
    });
    expect((await failWith(down)).code, 'network');
    final bad = MockApi({'POST /v1/studio/invites': (_) => (201, {'x': 1})});
    expect((await failWith(bad)).code, 'invalid_response');
  });
}
