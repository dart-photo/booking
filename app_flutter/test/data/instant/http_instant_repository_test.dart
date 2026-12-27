import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/id_token_source.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/instant/http_instant_repository.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/map/meet.dart';

import '../events/openapi_schema_check.dart';
import '../http/mock_api.dart';

Map<String, Object?> _request(String id, {String status = 'searching'}) => {
  'id': id,
  'customerId': 'cus1',
  'customerName': 'Lan',
  'customerAvatarUrl': null,
  'status': status,
  'packageCode': 'p60',
  'durationMin': 60,
  'photos': 30,
  'genre': 'portrait',
  'note': '',
  'meetPoint': {'lat': 10.77, 'lng': 106.69, 'name': 'Tao Đàn'},
  'areaLabel': 'Quận 1',
  'amountVnd': 690000,
  'earningVnd': 690000,
  'platformFeeBp': 0,
  'arrivedCancelPhotographerPercent': 50,
  'payMethod': null,
  'paid': false,
  'committed': false,
  'round': 1,
  'invitedTotal': 0,
  'roundsWithInvites': 0,
  'candidates': <Object?>[],
  'offers': <Object?>[],
  'pendingInviteIds': <Object?>[],
  'roundEnded': false,
  'photographerId': null,
  'photographer': null,
  'chatId': null,
  'etaMinutes': null,
  'assignedAt': null,
  'freeCancelUntil': null,
  'lateDeadlineAt': null,
  'startedRouteAt': null,
  'arrivedAt': null,
  'startedAt': null,
  'shootEndsAt': null,
  'finishedAt': null,
  'completedAt': null,
  'cancelledAt': null,
  'cancelledBy': null,
  'cancelRule': null,
  'refundPercent': null,
  'feeVnd': null,
  'searchDeadlineAt': null,
  'paymentDeadlineAt': null,
};

Map<String, Object?> _offer(String id, String expiresAt) => {
  'id': id,
  'requestId': 'req1',
  'round': 1,
  'offeredAt': '2026-12-01T02:00:00.000Z',
  'expiresAt': expiresAt,
  'outcome': 'pending',
  'packageCode': 'p60',
  'durationMin': 60,
  'photos': 30,
  'genre': 'portrait',
  'areaLabel': 'Quận 1',
  'distanceKm': 2.1,
  'etaMinutes': 8,
  'earningVnd': 552000,
  'note': '',
  'invitedCount': 3,
};

void main() {
  late FakeRealtimeChannel channel;
  final contract = OpenApiSchemaCheck();

  setUp(() => channel = FakeRealtimeChannel());

  var n = 0;
  HttpInstantRepository make(
    MockApi mock, {
    String? uid = 'u1',
    DateTime Function()? now,
  }) =>
      HttpInstantRepository(
        now: now,
        api: mock.api(),
        uid: uid,
        channel: channel,
        newKey: () => 'key${n++}',
      );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  Map<String, Object?> bodyOf(MockApi mock, int i) =>
      jsonDecode(mock.requests[i].body) as Map<String, Object?>;

  test('watchRequest emits, refetches on instant:<id>, emits null on permission_denied', () async {
    var calls = 0;
    final mock = MockApi({
      'GET /v1/instant/requests/req1': (_) {
        calls++;
        return switch (calls) {
          1 => (200, _request('req1')),
          2 => (200, _request('req1', status: 'assigned')),
          _ => (403, apiError('permission_denied')),
        };
      },
    });
    final seen = <InstantRequest?>[];
    final sub = make(mock).watchRequest('req1').listen(seen.add);
    await settle();
    expect(seen.map((r) => r?.status), [InstantStatus.searching]);
    expect(channel.listenersFor('instant:req1'), 1);
    channel.emit(const ChangeEvent(topic: 'instant:req1', kind: 'changed'));
    await settle();
    expect(seen.last?.status, InstantStatus.assigned);
    channel.emit(const ChangeEvent(topic: 'instant:req1', kind: 'changed'));
    await settle();
    expect(seen.length, 3);
    expect(seen.last, isNull);
    await sub.cancel();
    expect(channel.listenersFor('instant:req1'), 0);
  });

  test('watchRequest of a missing request is null (404)', () async {
    final mock = MockApi();
    expect(await make(mock).watchRequest('nope').first, isNull);
  });

  test('watchTrack subscribes to instant:<id>:track and reads not_found as null', () async {
    var has = true;
    final mock = MockApi({
      'GET /v1/instant/requests/req1/track': (_) => has
          ? (
              200,
              {
                'lat': 10.78,
                'lng': 106.7,
                'accuracyM': 9.0,
                'heading': null,
                'at': '2026-12-01T02:05:00.000Z',
              },
            )
          : (404, apiError('not_found')),
    });
    final seen = <InstantTrack?>[];
    final sub = make(mock).watchTrack('req1').listen(seen.add);
    await settle();
    expect(seen.single?.lat, 10.78);
    expect(channel.listenersFor('instant:req1:track'), 1);
    has = false;
    channel.emit(
      const ChangeEvent(topic: 'instant:req1:track', kind: 'changed'),
    );
    await settle();
    expect(seen.last, isNull);
    await sub.cancel();
  });

  test('createRequest posts the contract body with an Idempotency-Key', () async {
    final mock = MockApi({
      'POST /v1/instant/requests': (_) => (
        201,
        {
          'requestId': 'req1',
          'amountVnd': 690000,
          'round': 1,
          'candidateCount': 2,
          'discountVnd': 50000,
        },
      ),
    });
    final created = await make(mock).createRequest(
      packageCode: 'p60',
      genre: InstantGenre.couple,
      lat: 10.77,
      lng: 106.69,
      meetPointName: 'Tao Đàn',
      note: 'x',
    );
    expect(created, (requestId: 'req1', discountVnd: 50000));
    expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
    expect(contract.validate('CreateInstantRequest', bodyOf(mock, 0)), isEmpty);
    expect(bodyOf(mock, 0)['genre'], 'couple');
  });

  test('invite sends one Idempotency-Key and reuses it on retry', () async {
    final keys = <String?>[];
    var down = true;
    final repo = HttpInstantRepository(
      api: _flakyApi(
        () => down,
        keys,
        (_) => {'kind': 'invited', 'invited': ['ph1'], 'unavailable': <String>[]},
      ),
      uid: 'u1',
      channel: channel,
      newKey: () => 'k${n++}',
    );
    Future<InstantInviteResult> invite() => repo.invite(
      'req1',
      photographerIds: ['ph1'],
      skipped: [],
      expectedAmountVnd: 690000,
      payMethod: PayMethod.momo,
    );
    await expectLater(invite(), throwsA(const InstantError('network')));
    down = false;
    expect(await invite(), isA<InstantInvited>());
    expect(keys.length, 2);
    expect(keys[0], isNotEmpty);
    expect(keys[0], keys[1]);
    // A new user action (after the answer) gets a fresh key.
    await invite();
    expect(keys[2], isNot(keys[0]));
  });

  test('invite body follows the contract', () async {
    final mock = MockApi({
      'POST /v1/instant/requests/req1/invites': (_) => (
        200,
        {'kind': 'invited', 'invited': ['ph1'], 'unavailable': <String>[]},
      ),
    });
    await make(mock).invite(
      'req1',
      photographerIds: ['ph1'],
      skipped: ['ph2'],
      expectedAmountVnd: 690000,
      payMethod: PayMethod.momo,
    );
    expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
    expect(contract.validate('InviteInstantRequest', bodyOf(mock, 0)), isEmpty);
    expect(bodyOf(mock, 0)['payMethod'], 'momo');
    await make(mock).invite(
      'req1',
      photographerIds: ['ph1'],
      skipped: [],
      expectedAmountVnd: 690000,
    );
    expect(bodyOf(mock, 1).containsKey('payMethod'), isFalse);
  });

  test('a transport failure keeps the key; the same action reuses it, a new action does not', () async {
    final keys = <String?>[];
    var down = true;
    final repo = HttpInstantRepository(
      api: _flakyApi(() => down, keys),
      uid: 'u1',
      channel: channel,
      newKey: () => 'k${n++}',
    );
    await expectLater(
      repo.confirmComplete('req1'),
      throwsA(const InstantError('network')),
    );
    down = false;
    await repo.confirmComplete('req1');
    expect(keys.length, 2);
    expect(keys[0], keys[1]);
    await repo.confirmComplete('req1');
    expect(keys[2], isNot(keys[0]));
  });

  /// An API that answers [statuses] in turn (then 200 with [ok]) and records
  /// each request's Idempotency-Key.
  ApiClient statusApi(List<(int, String)> statuses, List<String?> keys, Object ok) {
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

  const createOk = {
    'requestId': 'req1',
    'amountVnd': 1,
    'round': 1,
    'candidateCount': 1,
  };
  const inviteOk = {
    'kind': 'invited',
    'invited': ['ph1'],
    'unavailable': <String>[],
  };
  const cancelOk = {
    'rule': 'full_refund',
    'refundPercent': 100,
    'refundVnd': 1,
    'feeVnd': 0,
    'amountVnd': 1,
    'status': 'cancelled_by_customer',
  };

  final retryActions = <String, (Object, Future<void> Function(HttpInstantRepository))>{
    'invite': (
      inviteOk,
      (r) => r.invite(
        'req1',
        photographerIds: ['ph1'],
        skipped: [],
        expectedAmountVnd: 1,
        payMethod: PayMethod.momo,
      ),
    ),
    'createRequest': (
      createOk,
      (r) => r.createRequest(
        packageCode: 'p60',
        genre: InstantGenre.portrait,
        lat: 10.7,
        lng: 106.7,
        meetPointName: 'x',
      ),
    ),
    'cancel': (
      cancelOk,
      (r) async {
        await r.cancel(
          'req1',
          dryRun: false,
          expected: const InstantCancelQuote(
            rule: InstantCancelRule.fullRefund,
            ruleCode: 'full_refund',
            refundVnd: 1,
          ),
        );
      },
    ),
  };

  for (final MapEntry(key: action, value: (ok, run)) in retryActions.entries) {
    for (final (status, code) in const [
      (409, 'conflict'),
      (500, 'unknown'),
      (503, 'unavailable'),
    ]) {
      test('$action retried after $status $code reuses the same key', () async {
        final keys = <String?>[];
        final repo = HttpInstantRepository(
          api: statusApi([(status, code)], keys, ok),
          uid: 'u1',
          channel: channel,
          newKey: () => 'k${n++}',
        );
        await expectLater(run(repo), throwsA(isA<InstantError>()));
        await run(repo);
        expect(keys.length, 2);
        expect(keys[0], isNotEmpty);
        expect(keys[0], keys[1]);
        // The 2xx ended the action: the next one is a new key.
        await run(repo);
        expect(keys[2], isNot(keys[0]));
      });
    }

    test('$action after a definitive 4xx answer gets a fresh key', () async {
      final keys = <String?>[];
      final repo = HttpInstantRepository(
        api: statusApi([(409, 'not_eligible')], keys, ok),
        uid: 'u1',
        channel: channel,
        newKey: () => 'k${n++}',
      );
      await expectLater(run(repo), throwsA(const InstantError('not_eligible')));
      await run(repo);
      expect(keys[1], isNot(keys[0]));
    });
  }

  test('an unauthenticated answer is permission_denied', () async {
    final mock = MockApi({
      'POST /v1/instant/offers/o1/answer': (_) =>
          (401, apiError('unauthenticated')),
    });
    await expectLater(
      make(mock).answerOffer('o1', accept: true),
      throwsA(const InstantError('permission_denied')),
    );
  });

  test('shareTrack rethrows a permission error', () async {
    final mock = MockApi({
      'PUT /v1/instant/requests/req1/track': (_) =>
          (403, apiError('permission_denied')),
    });
    await expectLater(
      make(mock).shareTrack('req1', lat: 1, lng: 1, accuracyM: 1),
      throwsA(const InstantError('permission_denied')),
    );
  });

  test('watchMeetPoint reads the other person, null while they do not share', () async {
    Object? other = {
      'lat': 10.78,
      'lng': 106.7,
      'accuracyM': 9.0,
      'heightM': 4.0,
      // An hour off the phone's clock: only the age counts.
      'at': '2026-12-01T01:05:00.000Z',
      'ageSeconds': 40,
      'avatar': 'photo',
      'avatarUrl': 'https://cdn.test/a.jpg',
    };
    final mock = MockApi({
      'GET /v1/instant/requests/req1/meet-point': (_) =>
          (200, {'other': other}),
    });
    final seen = <MeetPerson?>[];
    final phone = DateTime.utc(2026, 12, 1, 2, 5);
    final sub = make(mock, now: () => phone).watchMeetPoint('req1').listen(seen.add);
    await settle();
    expect(seen.single?.at, const MapPoint(lat: 10.78, lng: 106.7));
    expect(seen.single?.heightM, 4);
    expect(seen.single?.avatarUrl, 'https://cdn.test/a.jpg');
    expect(MeetAvatar.of('scooter'), MeetAvatar.photo);
    expect(
      seen.single?.seenAt,
      phone.subtract(const Duration(seconds: 40)),
    );
    other = null;
    channel.emit(const ChangeEvent(topic: 'instant:req1:meet', kind: 'changed'));
    await settle();
    expect(seen.last, isNull);
    await sub.cancel();
  });

  test('shareMeetPoint puts the point, stopMeetPoint deletes it; a refused '
      'point is dropped', () async {
    var status = 200;
    final mock = MockApi({
      'PUT /v1/instant/requests/req1/meet-point': (_) => status == 200
          ? (200, <String, Object?>{})
          : (403, apiError('not_eligible')),
      'DELETE /v1/instant/requests/req1/meet-point': (_) =>
          (200, <String, Object?>{}),
    });
    final repo = make(mock);
    final me = MeetPerson(
      at: const MapPoint(lat: 10.78, lng: 106.7),
      accuracyM: 5,
      seenAt: DateTime.utc(2026),
      avatar: MeetAvatar.motorbike,
    );
    await repo.shareMeetPoint('req1', me);
    expect(bodyOf(mock, 0), containsPair('avatar', 'motorbike'));
    status = 403;
    await repo.shareMeetPoint('req1', me);
    await repo.stopMeetPoint('req1');
    expect(mock.requests.map((r) => r.method), ['PUT', 'PUT', 'DELETE']);
  });

  test('presence must be {presence: null|row}; anything else is malformed', () async {
    for (final body in <Object?>[
      null,
      {'online': true},
      {'other': 1},
    ]) {
      final repo = make(MockApi({'GET /v1/instant/presence': (_) => (200, body)}));
      await expectLater(
        repo.watchPresence().first,
        throwsA(const InstantError('unknown')),
        reason: '$body',
      );
    }
  });

  test('cancel dryRun returns the quote and sends dryRun:true', () async {
    final mock = MockApi({
      'POST /v1/instant/requests/req1/cancel': (_) => (
        200,
        {
          'rule': 'arrived',
          'refundPercent': 50,
          'refundVnd': 345000,
          'feeVnd': 345000,
          'amountVnd': 690000,
          'status': 'assigned',
        },
      ),
    });
    final repo = make(mock);
    final quote = await repo.cancel('req1', dryRun: true);
    expect(quote.rule, InstantCancelRule.arrived);
    expect(quote.refundVnd, 345000);
    expect(bodyOf(mock, 0), {'dryRun': true});
    expect(mock.requests[0].headers['idempotency-key'], isNull);

    await repo.cancel('req1', dryRun: false, expected: quote);
    expect(bodyOf(mock, 1), {
      'dryRun': false,
      'expectedRule': 'arrived',
      'expectedRefundVnd': 345000,
    });
    expect(mock.requests[1].headers['idempotency-key'], isNotEmpty);
    expect(contract.validate('CancelInstantRequest', bodyOf(mock, 1)), isEmpty);
  });

  test('setLiveShutter maps reasons and sends the location', () async {
    final mock = MockApi({
      'PUT /v1/instant/presence': (_) => (
        200,
        {
          'online': false,
          'reasons': ['phone_required', 'price_list_not_accepted', 'nope'],
        },
      ),
    });
    final reasons = await make(mock).setLiveShutter(
      online: true,
      location: (lat: 10.7, lng: 106.7, accuracyM: 20),
    );
    expect(reasons, [
      LiveShutterReason.phoneRequired,
      LiveShutterReason.priceListNotAccepted,
      LiveShutterReason.notAcceptingOrders,
    ]);
    expect(contract.validate('SetLiveShutterRequest', bodyOf(mock, 0)), isEmpty);
    expect(bodyOf(mock, 0)['location'], {
      'lat': 10.7,
      'lng': 106.7,
      'accuracyM': 20.0,
    });
  });

  test('heartbeat refusals leave as errors, not_eligible too', () async {
    var code = 'not_eligible';
    final mock = MockApi({
      'PUT /v1/instant/presence/heartbeat': (_) => (409, apiError(code)),
    });
    final repo = make(mock);
    await expectLater(
      repo.heartbeat(lat: 10.7, lng: 106.7, accuracyM: 30),
      throwsA(const InstantError('not_eligible')),
    );
    expect(
      contract.validate('HeartbeatInstantPresenceRequest', bodyOf(mock, 0)),
      isEmpty,
    );
    code = 'permission_denied';
    await expectLater(
      repo.heartbeat(lat: 10.7, lng: 106.7, accuracyM: 30),
      throwsA(const InstantError('permission_denied')),
    );
  });

  test('shareTrack sends heading; not_eligible leaves as an error', () async {
    final mock = MockApi({
      'PUT /v1/instant/requests/req1/track': (_) =>
          (409, apiError('not_eligible')),
    });
    await expectLater(
      make(mock).shareTrack(
        'req1',
        lat: 10.7,
        lng: 106.7,
        accuracyM: 12,
        heading: 90,
      ),
      throwsA(const InstantError('not_eligible')),
    );
    expect(contract.validate('ShareInstantTrackRequest', bodyOf(mock, 0)), isEmpty);
    expect(bodyOf(mock, 0)['heading'], 90.0);
  });

  test('answerOffer returns the request id and sends accept', () async {
    final mock = MockApi({
      'POST /v1/instant/offers/o1/answer': (_) => (
        200,
        {'outcome': 'accepted', 'requestId': 'req7'},
      ),
    });
    expect(await make(mock).answerOffer('o1', accept: true), 'req7');
    expect(bodyOf(mock, 0), {'accept': true});
  });

  test('noShowQuote and updateJob use job-actions', () async {
    final mock = MockApi({
      'POST /v1/instant/requests/req1/job-actions': (r) {
        final body = jsonDecode(r.body) as Map<String, Object?>;
        return body['dryRun'] == true
            ? (
                200,
                {
                  'status': 'arrived',
                  'rule': 'no_show',
                  'refundPercent': 0,
                  'refundVnd': 0,
                  'feeVnd': 690000,
                  'amountVnd': 690000,
                },
              )
            : (200, {'status': 'en_route'});
      },
    });
    final repo = make(mock);
    final q = await repo.noShowQuote('req1');
    expect(q.rule, InstantCancelRule.noShow);
    expect(q.feeVnd, 690000);
    expect(
      await repo.updateJob(
        'req1',
        InstantJobAction.startRoute,
        location: (lat: 10.7, lng: 106.7, accuracyM: 20),
      ),
      InstantStatus.enRoute,
    );
    expect(contract.validate('UpdateInstantJobRequest', bodyOf(mock, 0)), isEmpty);
    expect(contract.validate('UpdateInstantJobRequest', bodyOf(mock, 1)), isEmpty);
  });

  test('watchPresence reads null and the wrapped row, on user:<uid>:instant', () async {
    var body = <String, Object?>{'presence': null};
    final mock = MockApi({'GET /v1/instant/presence': (_) => (200, body)});
    final repo = make(mock);
    expect(await repo.watchPresence().first, isNull);
    body = {
      'presence': {'online': true, 'helpReady': false, 'priceListVersion': 1},
    };
    expect((await repo.watchPresence().first)?.online, isTrue);
    final sub = repo.watchPresence().listen((_) {});
    await settle();
    expect(channel.listenersFor('user:u1:instant'), 1);
    await sub.cancel();
  });

  test('watchPendingOffers sorts by expiry, drops unreadable rows, uses user:<uid>:instant', () async {
    final mock = MockApi({
      'GET /v1/instant/offers': (_) => (
        200,
        {
          'items': [
            _offer('o2', '2026-12-01T02:02:00.000Z'),
            _offer('o1', '2026-12-01T02:01:00.000Z'),
            {..._offer('o3', '2026-12-01T02:00:30.000Z'), 'genre': 'x'},
          ],
        },
      ),
    });
    final seen = <List<InstantOffer>>[];
    final sub = make(mock).watchPendingOffers().listen(seen.add);
    await settle();
    expect(seen.single.map((o) => o.id), ['o1', 'o2']);
    expect(mock.requests.single.url.queryParameters, {'status': 'pending'});
    expect(channel.listenersFor('user:u1:instant'), 1);
    await sub.cancel();
  });

  test('watchMyActiveJob reads the id then the request; null without a job', () async {
    var id = 'req1';
    final mock = MockApi({
      'GET /v1/instant/jobs/active': (_) => (200, {'requestId': id}),
      'GET /v1/instant/requests/req1': (_) =>
          (200, _request('req1', status: 'assigned')),
    });
    final repo = make(mock);
    final job = await repo.watchMyActiveJob().first;
    expect(job?.id, 'req1');
    final jobSub = repo.watchMyActiveJob().listen((_) {});
    await settle();
    expect(channel.listenersFor('user:u1:instant'), 1);
    await jobSub.cancel();
    mock.requests.clear();
    await repo.watchMyActiveJob().first;
    expect(mock.calls, [
      'GET /v1/instant/jobs/active',
      'GET /v1/instant/requests/req1',
    ]);
    final none = make(
      MockApi({
        'GET /v1/instant/jobs/active': (_) => (200, {'requestId': null}),
      }),
    );
    expect(await none.watchMyActiveJob().first, isNull);
    id = 'x';
  });

  test('watchCustomerContact maps the contact and is null on not_found', () async {
    var found = true;
    final mock = MockApi({
      'GET /v1/instant/requests/req1/contact': (_) => found
          ? (
              200,
              {
                'name': 'Lan',
                'phone': '+84903123456',
                'allowZalo': true,
                'allowWhatsApp': false,
              },
            )
          : (404, apiError('not_found')),
    });
    final repo = make(mock);
    expect((await repo.watchCustomerContact('req1').first)?.phone, '+84903123456');
    final sub = repo.watchCustomerContact('req1').listen((_) {});
    await settle();
    expect(channel.listenersFor('instant:req1'), 1);
    await sub.cancel();
    found = false;
    expect(await repo.watchCustomerContact('req1').first, isNull);
  });

  test('myActiveRequestId, config, checkPayment, tick, nextCandidates, saveSettings', () async {
    final mock = MockApi({
      'GET /v1/instant/requests/active': (_) => (200, {'requestId': 'req9'}),
      'GET /v1/instant/config': (_) => (
        200,
        {
          'enabled': true,
          'priceListVersion': 1,
          'platformFeeBp': 0,
          'instantArrivedCancelPhotographerPercent': 50,
          'packages': [
            {'code': 'p60', 'durationMin': 60, 'photos': 30, 'priceVnd': 690000},
          ],
          'cityNames': ['TP.HCM'],
        },
      ),
      'POST /v1/instant/requests/req1/payment-check': (_) => (
        200,
        {'paid': true, 'status': 'searching'},
      ),
      'POST /v1/instant/requests/req1/tick': (_) => (
        200,
        {'status': 'searching'},
      ),
      'POST /v1/instant/requests/req1/candidates': (_) => (
        200,
        {'round': 2, 'candidateCount': 1, 'status': 'choosing'},
      ),
      'PUT /v1/instant/settings': (_) => (
        200,
        {'priceListVersion': 1, 'helpReady': true, 'borderOnly': true},
      ),
    });
    final repo = make(mock);
    expect(await repo.myActiveRequestId(), 'req9');
    expect((await repo.config()).packages.single.code, 'p60');
    expect(await repo.checkPayment('req1'), isTrue);
    await repo.tick('req1');
    await repo.nextCandidates('req1', skipped: ['a']);
    await repo.saveSettings(
      acceptPriceListVersion: 1,
      helpReady: true,
      borderOnly: true,
    );
    expect(bodyOf(mock, 5)['borderOnly'], isTrue);
    expect(
      contract.validate('NextInstantCandidatesRequest', bodyOf(mock, 4)),
      isEmpty,
    );
    expect(
      contract.validate('SaveInstantSettingsRequest', bodyOf(mock, 5)),
      isEmpty,
    );
  });

  test('signed-out own-data calls are empty and call nothing', () async {
    final mock = MockApi();
    final repo = make(mock, uid: null);
    expect(await repo.watchPresence().first, isNull);
    expect(await repo.watchPendingOffers().first, isEmpty);
    expect(await repo.watchMyActiveJob().first, isNull);
    expect(await repo.watchRequest('req1').first, isNull);
    expect(await repo.myActiveRequestId(), isNull);
    expect(mock.requests, isEmpty);
  });

  group('error table', () {
    for (final code in const [
      'not_eligible',
      'conflict',
      'limit_exceeded',
      'blocked',
      'permission_denied',
      'not_found',
      'invalid_argument',
      'deadline_passed',
      'something_new',
    ]) {
      test('$code passes through as InstantError($code)', () async {
        final mock = MockApi({
          'POST /v1/instant/offers/o1/answer': (_) => (409, apiError(code)),
        });
        await expectLater(
          make(mock).answerOffer('o1', accept: true),
          throwsA(InstantError(code)),
        );
      });
    }

    test('an unknown code reads as the unknown kind', () {
      expect(const InstantError('something_new').kind, InstantErrorKind.unknown);
      expect(const InstantError('deadline_passed').kind, InstantErrorKind.deadlinePassed);
    });

    test('a transport failure is network', () async {
      final repo = HttpInstantRepository(
        api: _flakyApi(() => true, []),
        uid: 'u1',
        channel: channel,
      );
      await expectLater(
        repo.answerOffer('o1', accept: true),
        throwsA(const InstantError('network')),
      );
    });

    test('a malformed answer is unknown', () async {
      final mock = MockApi({
        'POST /v1/instant/offers/o1/answer': (_) => (200, {'outcome': 'accepted'}),
      });
      await expectLater(
        make(mock).answerOffer('o1', accept: true),
        throwsA(const InstantError('unknown')),
      );
    });
  });
}

/// An API whose transport is cut while [down]; every request's
/// Idempotency-Key lands in [keys], and [answer] is the 200 body otherwise.
ApiClient _flakyApi(
  bool Function() down,
  List<String?> keys, [
  Object? Function(http.Request)? answer,
]) => ApiClient(
  baseUrl: Uri.parse('http://api.test'),
  tokens: const StaticIdTokenSource('t0'),
  client: MockClient((request) async {
    keys.add(request.headers['idempotency-key']);
    if (down()) throw http.ClientException('offline');
    return jsonResponse(200, answer?.call(request) ?? {'status': 'completed'});
  }),
);
