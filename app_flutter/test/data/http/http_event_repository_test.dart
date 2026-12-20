import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/core/payments.dart';
import 'package:photobooking/data/events/event_draft.dart';
import 'package:photobooking/data/events/event_registration.dart';
import 'package:photobooking/data/events/event_repository.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/events/http_event_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/organizer/organizer.dart';

import '../events/openapi_schema_check.dart';
import 'mock_api.dart';

Map<String, Object?> _summary(String id) => {
  'id': id,
  'title': 'Sự kiện $id',
  'type': 'photo_walk',
  'status': 'open',
  'host': {'type': 'platform'},
  'createdBy': 'staff1',
  'startAt': '2026-12-12T01:00:00.000Z',
  'endAt': '2026-12-12T03:00:00.000Z',
  'location': {'name': 'Hồ Gươm'},
  'price': 0,
  'capacity': 20,
  'registeredCount': 3,
  'heldCount': 1,
  'coverUrl': null,
  'createdAt': '2026-11-30T00:00:00.000Z',
};

Map<String, Object?> _detail(String id) => {
  ..._summary(id),
  'description': 'Mô tả',
  'hashtag': 'Tag$id',
  'coverPath': 'f1',
  'registrationDeadline': '2026-12-11T01:00:00.000Z',
};

Map<String, Object?> _reg(String id, {String status = 'paid'}) => {
  'id': id,
  'eventId': 'e1',
  'userId': 'u1',
  'userName': 'Khách',
  'quantity': 1,
  'amount': 0,
  'status': status,
  'createdAt': '2026-12-02T00:00:00.000Z',
};

Map<String, Object?> _page(List<Object?> items, [String? next]) => {
  'items': items,
  'next': next,
};

class _CoverUploader implements MediaUploader {
  ({String storagePath, ImagePurpose purpose})? last;
  String? fileId = 'f9';
  Object? failure;
  final deleted = <String>[];

  @override
  Stream<UploadEvent> upload(
    PickedImage image, {
    required String storagePath,
    required ImagePurpose purpose,
    String? chatId,
  }) async* {
    last = (storagePath: storagePath, purpose: purpose);
    if (failure != null) throw failure!;
    yield const UploadEvent.progress(0.5);
    yield UploadEvent.done(
      UploadedMedia(
        url: 'https://cdn.test/share/f9.jpg',
        storagePath: 'f9',
        fileId: fileId,
      ),
    );
  }

  @override
  Future<void> delete(String storagePath) async => deleted.add(storagePath);
}

void main() {
  late FakeRealtimeChannel channel;
  late _CoverUploader uploader;
  final contract = OpenApiSchemaCheck();

  setUp(() {
    channel = FakeRealtimeChannel();
    uploader = _CoverUploader();
  });

  HttpEventRepository make(MockApi mock, {String? uid = 'u1'}) =>
      HttpEventRepository(
        api: mock.api(),
        uploader: uploader,
        uid: uid,
        channel: channel,
      );

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  Map<String, Object?> bodyOf(MockApi mock, int i) =>
      jsonDecode(mock.requests[i].body) as Map<String, Object?>;

  test('list sends type, freeOnly, from, after, limit and parses next', () async {
    final mock = MockApi({
      'GET /v1/events/upcoming': (_) => (
        200,
        _page([_summary('e1'), _summary('e2')], 'CUR2'),
      ),
    });
    final page = await make(mock).list(
      type: EventType.workshop,
      freeOnly: true,
      from: DateTime.utc(2026, 12, 1, 5),
      cursor: 'CUR1',
      limit: 2,
    );
    expect(mock.requests.single.url.queryParameters, {
      'type': 'workshop',
      'freeOnly': 'true',
      'from': '2026-12-01T05:00:00.000Z',
      'after': 'CUR1',
      'limit': '2',
    });
    expect(page.events.map((e) => e.id), ['e1', 'e2']);
    expect(page.nextCursor, 'CUR2');
  });

  test('list leaves freeOnly, type and after out when unset', () async {
    final mock = MockApi({
      'GET /v1/events/upcoming': (_) => (200, _page(const [])),
    });
    final page = await make(mock).list(from: DateTime.utc(2026, 12, 1));
    expect(mock.requests.single.url.queryParameters.keys.toSet(), {
      'from',
      'limit',
    });
    expect(page.events, isEmpty);
    expect(page.nextCursor, isNull);
  });

  test('watchEvent refetches on event:e1 and event:e1:seats and emits null on 404', () async {
    var n = 0;
    final mock = MockApi({
      'GET /v1/events/e1': (_) {
        n++;
        return n < 3 ? (200, _detail('e1')) : (404, apiError('not_found'));
      },
    });
    final seen = <Object?>[];
    final sub = make(mock).watchEvent('e1').listen(seen.add);
    await settle();
    expect(seen.length, 1);
    channel.emit(const ChangeEvent(topic: 'event:e1', kind: 'changed'));
    await settle();
    expect(seen.length, 2);
    channel.emit(const ChangeEvent(topic: 'event:e1:seats', kind: 'changed'));
    await settle();
    expect(seen.length, 3);
    expect(seen.last, isNull);
    await sub.cancel();
  });

  test('watchMine, watchHostInvitations, watchMyTickets and watchMyRegistration use their topics', () async {
    final mock = MockApi({
      'GET /v1/me/events': (_) => (200, _page([_summary('e1')])),
      'GET /v1/me/event-invitations': (_) => (200, _page([_detail('e2')])),
      'GET /v1/me/tickets': (_) => (200, _page([_reg('r1')])),
      'GET /v1/events/e1/registrations/me': (_) => (
        200,
        {'registration': _reg('r1')},
      ),
    });
    final repo = make(mock);
    final mine = <List<EventSummary>>[];
    final invites = <Object?>[];
    final tickets = <List<EventRegistration>>[];
    final mineReg = <EventRegistration?>[];
    final subs = [
      repo.watchMine().listen(mine.add),
      repo.watchHostInvitations().listen(invites.add),
      repo.watchMyTickets().listen(tickets.add),
      repo.watchMyRegistration('e1').listen(mineReg.add),
    ];
    await settle();
    expect(mine.single.single.id, 'e1');
    expect(invites.length, 1);
    expect(tickets.single.single.id, 'r1');
    expect(mineReg.single?.id, 'r1');
    expect(channel.listenersFor('user:u1:events'), 1);
    expect(channel.listenersFor('user:u1:event_invitations'), 1);
    expect(channel.listenersFor('user:u1:tickets'), 2);
    for (final s in subs) {
      await s.cancel();
    }
  });

  test('watchMyRegistration is null when there is none', () async {
    final mock = MockApi({
      'GET /v1/events/e1/registrations/me': (_) => (
        200,
        {'registration': null},
      ),
    });
    expect(await make(mock).watchMyRegistration('e1').first, isNull);
  });

  test('own-data watches of a signed-out user are empty and call nothing', () async {
    final mock = MockApi();
    final repo = make(mock, uid: null);
    expect(await repo.watchMine().first, isEmpty);
    expect(await repo.watchHostInvitations().first, isEmpty);
    expect(await repo.watchMyTickets().first, isEmpty);
    expect(await repo.watchMyRegistration('e1').first, isNull);
    expect(mock.requests, isEmpty);
  });

  test('a paged list follows next until it is exhausted', () async {
    final mock = MockApi({
      'GET /v1/me/tickets': (r) => r.url.queryParameters['after'] == null
          ? (200, _page([_reg('r1')], 'P2'))
          : r.url.queryParameters['after'] == 'P2'
          ? (200, _page([_reg('r2')], 'P3'))
          : (200, _page([_reg('r3')])),
    });
    final all = await make(mock).watchMyTickets().first;
    expect(all.map((r) => r.id), ['r1', 'r2', 'r3']);
    expect(mock.requests.map((r) => r.url.queryParameters['after']), [
      null,
      'P2',
      'P3',
    ]);
  });

  test('watchVenueRequests sends spotId and uses spot:{id}:venue_requests', () async {
    final mock = MockApi({
      'GET /v1/venue-requests': (_) => (200, _page([_detail('e1')])),
    });
    final seen = <Object?>[];
    final sub = make(mock).watchVenueRequests('s1').listen(seen.add);
    await settle();
    expect(mock.requests.single.url.queryParameters['spotId'], 's1');
    expect(channel.listenersFor('spot:s1:venue_requests'), 1);
    expect(seen.length, 1);
    await sub.cancel();
  });

  test('paged lists ask for the largest page the server allows', () async {
    final mock = MockApi({
      'GET /v1/events/e1/registrations': (_) => (200, _page([_reg('r1')])),
      'GET /v1/me/tickets': (_) => (200, _page([_reg('r1')])),
    });
    final repo = make(mock);
    await repo.watchRegistrations('e1').first;
    await repo.watchMyTickets().first;
    expect(mock.requests.map((r) => r.url.queryParameters['limit']), [
      '100',
      '100',
    ]);
  });

  test('watchRegistrations and watchEntryRegistrations send visitDay or fromDay', () async {
    final mock = MockApi({
      'GET /v1/events/e1/registrations': (_) => (200, _page([_reg('r1')])),
    });
    final repo = make(mock);
    final a = await repo.watchRegistrations('e1').first;
    final b = await repo.watchEntryRegistrations('e1', day: '2026-12-12').first;
    final c = await repo
        .watchEntryRegistrations('e1', fromDay: '2026-12-10')
        .first;
    expect(a.single.id, 'r1');
    expect(b.single.id, 'r1');
    expect(c.single.id, 'r1');
    expect(mock.requests[0].url.queryParameters.containsKey('visitDay'), isFalse);
    expect(mock.requests[1].url.queryParameters['visitDay'], '2026-12-12');
    expect(mock.requests[2].url.queryParameters['fromDay'], '2026-12-10');
    final sub = repo.watchRegistrations('e1').listen((_) {});
    await settle();
    expect(channel.listenersFor('event:e1:registrations'), 1);
    await sub.cancel();
  });

  test('watchRegistrationContact maps the contact and is null for a free ticket', () async {
    var free = false;
    final mock = MockApi({
      'GET /v1/events/e1/registrations/r1/contact': (_) => (
        200,
        {
          'contact': free
              ? null
              : {
                  'name': 'Khách',
                  'phone': '0901234567',
                  'allowZalo': true,
                  'allowWhatsApp': false,
                },
        },
      ),
    });
    final repo = make(mock);
    final c = await repo.watchRegistrationContact('e1', 'r1').first;
    expect(c?.phone, '0901234567');
    expect(c?.allowZalo, isTrue);
    free = true;
    expect(await repo.watchRegistrationContact('e1', 'r1').first, isNull);
  });

  test('saveDraft posts the draft with an Idempotency-Key and returns {eventId, hashtag}', () async {
    final mock = MockApi({
      'POST /v1/events/drafts': (_) => (
        200,
        {'eventId': 'e1', 'hashtag': 'Tag1'},
      ),
    });
    final saved = await make(mock).saveDraft(
      const EventDraft(eventId: 'e1', title: 'Đi chụp', priceVnd: 0),
    );
    expect(saved, (eventId: 'e1', hashtag: 'Tag1'));
    final req = mock.requests.single;
    expect(req.headers['idempotency-key'], isNotEmpty);
    final body = bodyOf(mock, 0);
    expect(body['title'], 'Đi chụp');
    expect(body['price'], 0);
    expect(body.containsKey('coverUrl'), isFalse);
    expect(contract.validate('SaveEventDraftRequest', body), isEmpty);
  });

  test('a draft without a price sends none, so null stays "not chosen yet"', () async {
    final mock = MockApi({
      'POST /v1/events/drafts': (_) => (
        200,
        {'eventId': 'e1', 'hashtag': ''},
      ),
    });
    await make(mock).saveDraft(const EventDraft(title: 'x'));
    expect(bodyOf(mock, 0).containsKey('price'), isFalse);
  });

  test('uploadCover runs create, upload, complete and coverPathOf returns the file id', () async {
    final mock = MockApi();
    final repo = make(mock);
    final url = await repo.uploadCover(
      'e1',
      const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
    );
    expect(url, 'https://cdn.test/share/f9.jpg');
    expect(uploader.last!.purpose, ImagePurpose.share);
    expect(repo.coverPathOf(url), 'f9');
    expect(repo.coverPathOf('https://other.test/x.jpg'), isNull);
  });

  test('a saved draft carrying the uploaded cover sends the file id as coverPath', () async {
    final mock = MockApi({
      'POST /v1/events/drafts': (_) => (
        200,
        {'eventId': 'e1', 'hashtag': 'T'},
      ),
    });
    final repo = make(mock);
    final url = await repo.uploadCover(
      'e1',
      const PickedImage(path: '/tmp/a.jpg', name: 'a.jpg'),
    );
    await repo.saveDraft(EventDraft(eventId: 'e1', title: 'x', coverUrl: url));
    final body = bodyOf(mock, 0);
    expect(body['coverPath'], 'f9');
    expect(body.containsKey('coverUrl'), isFalse);
    expect(contract.validate('SaveEventDraftRequest', body), isEmpty);
  });

  test('uploadCover without a file id is an error, never a storage path', () async {
    uploader.fileId = null;
    final repo = make(MockApi());
    await expectLater(
      repo.uploadCover('e1', const PickedImage(path: '/a', name: 'a')),
      throwsA(isA<EventError>()),
    );
  });

  test('uploadCover of a signed-out user is permission_denied', () async {
    final repo = make(MockApi(), uid: null);
    await expectLater(
      repo.uploadCover('e1', const PickedImage(path: '/a', name: 'a')),
      throwsA(
        isA<EventError>().having((e) => e.code, 'code', 'permission_denied'),
      ),
    );
  });

  test('deleteCover is DELETE /v1/files/{id} and never throws', () async {
    final mock = MockApi({
      'DELETE /v1/files/f9': (_) => (204, null),
    });
    final repo = make(mock);
    await repo.deleteCover('f9');
    expect(mock.calls, ['DELETE /v1/files/f9']);
    await repo.deleteCover('gone');
    expect(mock.calls.last, 'DELETE /v1/files/gone');
  });

  test('publish, cancelEvent, respondToHostConsent, cancelRegistration, checkTicketPayment and checkIn hit their paths', () async {
    final mock = MockApi({
      'POST /v1/events/e1/publish': (_) => (200, {'status': 'open'}),
      'POST /v1/events/e1/cancel': (_) => (
        200,
        {'paidRegistrationIds': <String>[], 'refunded': 0, 'failed': 0},
      ),
      'POST /v1/events/e1/host-consent': (_) => (204, null),
      'POST /v1/events/e1/registrations/r1/cancel': (_) => (
        200,
        {'status': 'refunded', 'refundPercent': 100},
      ),
      'POST /v1/events/e1/registrations/r1/check-payment': (_) => (
        200,
        {'paid': true, 'status': 'paid'},
      ),
      'POST /v1/events/e1/check-in': (_) => (
        200,
        {'name': 'Khách', 'quantity': 2},
      ),
    });
    final repo = make(mock);
    await repo.publish('e1');
    await repo.cancelEvent('e1');
    await repo.respondToHostConsent('e1', accept: true);
    final cancelled = await repo.cancelRegistration('e1', 'r1');
    final paid = await repo.checkTicketPayment('e1', 'r1');
    final inn = await repo.checkIn('e1', 'AB12');
    expect(mock.calls, [
      'POST /v1/events/e1/publish',
      'POST /v1/events/e1/cancel',
      'POST /v1/events/e1/host-consent',
      'POST /v1/events/e1/registrations/r1/cancel',
      'POST /v1/events/e1/registrations/r1/check-payment',
      'POST /v1/events/e1/check-in',
    ]);
    expect(bodyOf(mock, 2), {'accept': true});
    expect(bodyOf(mock, 5), {'ticketCode': 'AB12'});
    expect(contract.validate('HostConsentRequest', bodyOf(mock, 2)), isEmpty);
    expect(contract.validate('CheckInRequest', bodyOf(mock, 5)), isEmpty);
    expect(mock.requests[1].headers['idempotency-key'], isNotEmpty);
    expect(mock.requests[3].headers['idempotency-key'], isNotEmpty);
    expect(cancelled, (status: RegistrationStatus.refunded, refundPercent: 100));
    expect(paid, (paid: true, status: RegistrationStatus.paid));
    expect(inn, (name: 'Khách', quantity: 2));
  });

  test('register posts quantity, name, method with an Idempotency-Key and maps instructions and holdExpiresAt', () async {
    final mock = MockApi({
      'POST /v1/events/e1/registrations': (_) => (
        201,
        {
          'registrationId': 'r1',
          'status': 'held',
          'paymentId': 'p1',
          'instructions': {
            'paymentId': 'p1',
            'subjectType': 'event_registration',
            'subjectId': 'r1',
            'method': 'bank_qr',
            'amount': 250000,
            'expiresAt': '2026-12-02T00:10:00.000Z',
            'transferCode': 'PB ABC123',
          },
          'holdExpiresAt': '2026-12-02T00:10:00.000Z',
        },
      ),
    });
    final out = await make(
      mock,
    ).register('e1', quantity: 2, name: 'Khách', method: PayMethod.bankQr);
    expect(bodyOf(mock, 0), {
      'quantity': 2,
      'name': 'Khách',
      'method': 'bank_qr',
    });
    expect(contract.validate('RegisterEventRequest', bodyOf(mock, 0)), isEmpty);
    expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
    expect(out.registrationId, 'r1');
    expect(out.status, RegistrationStatus.held);
    expect(out.paymentId, 'p1');
    expect(out.instructions?.transferCode, 'PB ABC123');
    expect(out.holdExpiresAt, DateTime.utc(2026, 12, 2, 0, 10));
  });

  test('register of a free ticket has no instructions and no hold', () async {
    final mock = MockApi({
      'POST /v1/events/e1/registrations': (_) => (
        201,
        {
          'registrationId': 'r1',
          'status': 'paid',
          'paymentId': null,
          'instructions': null,
          'holdExpiresAt': null,
        },
      ),
    });
    final out = await make(mock).register('e1', quantity: 1, name: 'K');
    expect(bodyOf(mock, 0).containsKey('method'), isFalse);
    expect(out.status, RegistrationStatus.paid);
    expect(out.instructions, isNull);
    expect(out.holdExpiresAt, isNull);
  });

  test('registerEntry hits /v1/entry-events/e1/registrations', () async {
    final mock = MockApi({
      'POST /v1/entry-events/e1/registrations': (_) => (
        201,
        {
          'registrationId': 'r9',
          'status': 'held',
          'paymentId': 'p9',
          'instructions': null,
          'holdExpiresAt': '2026-12-02T00:15:00.000Z',
        },
      ),
    });
    final out = await make(mock).registerEntry(
      eventId: 'e1',
      visitDay: '2026-12-12',
      items: const [EntryItem(ticketTypeId: 't1', qty: 2)],
      name: 'Khách',
      method: PayMethod.momo,
    );
    expect(bodyOf(mock, 0), {
      'visitDay': '2026-12-12',
      'items': [
        {'ticketTypeId': 't1', 'qty': 2},
      ],
      'name': 'Khách',
      'method': 'momo',
    });
    expect(
      contract.validate('EntryRegistrationRequest', bodyOf(mock, 0)),
      isEmpty,
    );
    expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
    expect(out.registrationId, 'r9');
  });

  test('registerEntry without a method sends bank_qr, which the contract requires', () async {
    final mock = MockApi({
      'POST /v1/entry-events/e1/registrations': (_) => (
        201,
        {
          'registrationId': 'r9',
          'status': 'held',
          'paymentId': null,
          'instructions': null,
          'holdExpiresAt': null,
        },
      ),
    });
    await make(mock).registerEntry(
      eventId: 'e1',
      visitDay: '2026-12-12',
      items: const [EntryItem(ticketTypeId: 't1', qty: 1)],
      name: 'K',
    );
    expect(bodyOf(mock, 0)['method'], 'bank_qr');
  });

  test('saveEntryDraft posts type entry and updateEntryEvent patches the event', () async {
    final mock = MockApi({
      'POST /v1/events/drafts': (_) => (
        200,
        {'eventId': 'e7', 'hashtag': ''},
      ),
      'PATCH /v1/events/e7': (_) => (200, _detail('e7')),
    });
    const draft = EntryEventDraft(
      spotId: 's1',
      startDay: '2026-12-12',
      endDay: '2026-12-20',
      openHours: OpenHours(start: '08:00', end: '17:00'),
      ticketTypes: [
        EntryTicketType(id: 't1', name: 'Người lớn', price: 50000),
      ],
    );
    final repo = make(mock);
    expect(await repo.saveEntryDraft(draft), 'e7');
    await repo.updateEntryEvent('e7', draft);
    expect(bodyOf(mock, 0)['type'], 'entry');
    expect(contract.validate('SaveEventDraftRequest', bodyOf(mock, 0)), isEmpty);
    expect(mock.requests[0].headers['idempotency-key'], isNotEmpty);
    expect(mock.calls[1], 'PATCH /v1/events/e7');
    expect(bodyOf(mock, 1).containsKey('eventId'), isFalse);
  });

  test('respondVenueConsent sends the fee only with accept', () async {
    final mock = MockApi({
      'POST /v1/events/e1/venue-consent': (_) => (204, null),
    });
    final repo = make(mock);
    await repo.respondVenueConsent('e1', accept: true, venueFeePerGuest: 20000);
    await repo.respondVenueConsent('e1', accept: false, venueFeePerGuest: 5);
    expect(bodyOf(mock, 0), {'accept': true, 'venueFeePerGuest': 20000});
    expect(bodyOf(mock, 1), {'accept': false});
  });

  group('errors', () {
    Future<Object> failing(int status, String code, {String? field}) async {
      final mock = MockApi({
        'POST /v1/events/e1/registrations': (_) => (
          status,
          {
            ...apiError(code),
            if (field != null) 'details': {'field': field},
          },
        ),
      });
      try {
        await make(mock).register('e1', quantity: 9, name: 'K');
      } catch (e) {
        return e;
      }
      fail('expected a refusal');
    }

    test('limit_exceeded → RegisterRefusal.limit, with the code and field kept', () async {
      final e = await failing(409, 'limit_exceeded', field: 'quantity');
      expect(e, isA<EventError>());
      expect(eventErrorCodeOf(e), 'limit_exceeded');
      expect(eventErrorFieldOf(e), 'quantity');
      expect(registerRefusalOf(e), RegisterRefusal.limit);
    });

    test('the table of codes passes through eventErrorCodeOf', () async {
      for (final code in [
        'sold_out',
        'deadline_passed',
        'phone_required',
        'conflict',
        'not_eligible',
        'not_found',
        'permission_denied',
        'invalid_argument',
      ]) {
        expect(eventErrorCodeOf(await failing(409, code)), code);
      }
      expect(
        registerRefusalOf(await failing(409, 'phone_required')),
        RegisterRefusal.phoneRequired,
      );
    });

    test('a network failure → EventError(network)', () async {
      final mock = MockApi({
        'POST /v1/events/e1/registrations': (_) =>
            throw http.ClientException('offline'),
      });
      await expectLater(
        make(mock).register('e1', quantity: 1, name: 'K'),
        throwsA(isA<EventError>().having((e) => e.code, 'code', 'network')),
      );
    });

    test('an unreadable answer is EventError(unknown)', () async {
      final mock = MockApi({
        'POST /v1/events/e1/registrations': (_) => (201, <Object?>[]),
      });
      await expectLater(
        make(mock).register('e1', quantity: 1, name: 'K'),
        throwsA(isA<EventError>().having((e) => e.code, 'code', 'unknown')),
      );
    });
  });
}
