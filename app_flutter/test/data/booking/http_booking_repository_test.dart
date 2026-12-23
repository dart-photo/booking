// test/data/booking/http_booking_repository_test.dart
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, DebugPrintCallback;
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/booking/http_booking_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';

import '../http/mock_api.dart';

Map<String, Object?> _booking(
  String id, {
  String status = 'requested',
  String customer = 'u1',
  Map<String, Object?>? extra,
}) => {
  'id': id,
  'customerId': customer,
  'photographerId': 'p1',
  'serviceId': 's1',
  'serviceSnapshot': {'name': 'Gói', 'price': 1000000, 'durationMinutes': 60},
  'day': '2026-11-02',
  'start': '09:00',
  'end': '10:00',
  'place': {'name': 'Hồ Gươm'},
  'status': status,
  'deposit': 1000000,
  'remaining': 0,
  'version': 1,
  'createdAt': '2026-11-01T02:00:00.000Z',
  'updatedAt': '2026-11-01T02:00:00.000Z',
  ...?extra,
};

Map<String, Object?> _checkout() => {
  'paymentId': 'pay1',
  'method': 'bank_qr',
  'amount': 1000000,
  'expiresAt': '2026-11-01T03:15:00.000Z',
  'transferCode': 'PB ABC123',
  'attempt': 1,
  'qrPayload': '000201',
};

void main() {
  late FakeRealtimeChannel channel;
  late DebugPrintCallback savedPrint;
  late List<String> logs;
  setUp(() {
    channel = FakeRealtimeChannel();
    logs = [];
    savedPrint = debugPrint;
    debugPrint = (m, {wrapWidth}) => logs.add(m ?? '');
  });
  tearDown(() => debugPrint = savedPrint);

  HttpBookingRepository make(MockApi mock) =>
      HttpBookingRepository(mock.api(), channel: channel);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  BookingErrorCode codeOf(Object e) => bookingErrorOf(e);

  group('lists', () {
    test('watchCustomerBookings pages through the list, drops drafts and refetches on user:<uid>:bookings', () async {
      var round = 0;
      final mock = MockApi({
        'GET /v1/bookings': (r) {
          expect(r.url.queryParameters['role'], 'customer');
          final after = r.url.queryParameters['after'];
          if (after == null) {
            round++;
            return (
              200,
              {
                'items': [
                  _booking('b1', status: round == 1 ? 'requested' : 'accepted'),
                  _booking('d1', status: 'draft'),
                  {'id': 'broken'},
                ],
                'next': 'c2',
              },
            );
          }
          expect(after, 'c2');
          return (
            200,
            {
              'items': [_booking('b2')],
              'next': null,
            },
          );
        },
      });
      final seen = <List<Booking>>[];
      final sub = make(mock).watchCustomerBookings('u1').listen(seen.add);
      await settle();
      expect(seen.single.map((b) => b.id), ['b1', 'b2']);
      expect(mock.requests.first.url.queryParameters['limit'], '100');

      channel.emit(const ChangeEvent(topic: 'user:u1:bookings', kind: 'changed'));
      await settle();
      expect(seen.length, 2);
      expect(seen.last.first.status, BookingStatus.accepted);
      await sub.cancel();
    });

    test('photographer and assignee lists ask for their role and topic', () async {
      final mock = MockApi({
        'GET /v1/bookings': (r) => (
          200,
          {
            'items': [_booking('b-${r.url.queryParameters['role']}')],
            'next': null,
          },
        ),
      });
      final repo = make(mock);
      expect((await repo.watchPhotographerBookings('p1').first).single.id, 'b-provider');
      expect((await repo.watchAssignedBookings('u1').first).single.id, 'b-assignee');
      expect(channel.listenersFor('user:p1:bookings'), 0, reason: 'closed after first');
    });

    test('topics are the ones the server emits', () async {
      final mock = MockApi({
        'GET /v1/bookings': (_) => (200, {'items': <Object?>[], 'next': null}),
      });
      final repo = make(mock);
      final subs = [
        repo.watchCustomerBookings('u1').listen((_) {}),
        repo.watchPhotographerBookings('p1').listen((_) {}),
        repo.watchAssignedBookings('u2').listen((_) {}),
      ];
      expect(channel.listenersFor('user:u1:bookings'), 1);
      expect(channel.listenersFor('user:p1:bookings'), 1);
      expect(channel.listenersFor('user:u2:assigned'), 1);
      for (final s in subs) {
        await s.cancel();
      }
    });

    test('a failed list is the repository exception, and the stream goes on', () async {
      var fail = true;
      final mock = MockApi({
        'GET /v1/bookings': (_) => fail
            ? (500, apiError('internal'))
            : (200, {'items': [_booking('b1')], 'next': null}),
      });
      final errors = <Object>[];
      final seen = <List<Booking>>[];
      final sub = make(mock)
          .watchCustomerBookings('u1')
          .listen(seen.add, onError: errors.add);
      await settle();
      expect(errors.single, isA<BookingException>());
      expect(codeOf(errors.single), BookingErrorCode.unknown);
      fail = false;
      channel.emit(const ChangeEvent(topic: 'user:u1:bookings', kind: 'changed'));
      await settle();
      expect(seen.single.single.id, 'b1');
      await sub.cancel();
    });
  });

  group('list rows', () {
    test('a studio booking without assignDeadline appears in every list', () async {
      final studio = _booking(
        'sb1',
        status: 'accepted',
        extra: {
          'isStudio': true,
          'assigneeId': 'u9',
          'assigneeKind': 'member',
          'assigneeAccepted': true,
          'assignStatus': 'assigned',
          'assignments': <Object?>[],
        },
      );
      final mock = MockApi({
        'GET /v1/bookings': (_) => (200, {'items': [studio], 'next': null}),
        'GET /v1/bookings/sb1': (_) => (200, studio),
      });
      final repo = make(mock);
      for (final list in [
        repo.watchCustomerBookings('u1'),
        repo.watchPhotographerBookings('p1'),
        repo.watchAssignedBookings('u9'),
      ]) {
        final b = (await list.first).single;
        expect(b.id, 'sb1');
        expect(b.studio?.assignDeadline, DateTime.utc(2026, 11, 2, 2));
      }
      expect((await repo.getBooking('sb1'))?.studio?.assignStatus.name, 'assigned');
      expect(logs, isEmpty);
    });

    test('a row it cannot read is reported with its id and the error code only', () async {
      final mock = MockApi({
        'GET /v1/bookings': (_) => (
          200,
          {
            'items': [
              _booking('b1'),
              {..._booking('bad1'), 'status': 'teleported', 'note': 'số 0903000001'},
              {'no': 'id'},
            ],
            'next': null,
          },
        ),
      });
      final list = await make(mock).watchCustomerBookings('u1').first;
      expect(list.map((b) => b.id), ['b1']);
      expect(logs.length, 2);
      expect(logs[0], contains('bookings'));
      expect(logs[0], contains('bad1'));
      expect(logs[0], contains(ApiException.malformed));
      expect(logs[1], contains('?'));
      expect(logs.join(), isNot(contains('0903')));
      expect(logs.join(), isNot(contains('teleported')));
    });

    test('a list that reaches the page cap says so', () async {
      var pages = 0;
      final mock = MockApi({
        'GET /v1/bookings': (_) {
          pages++;
          return (200, {'items': [_booking('b$pages')], 'next': 'c$pages'});
        },
      });
      final list = await make(mock).watchCustomerBookings('u1').first;
      expect(pages, 20);
      expect(list.length, 20);
      expect(logs.where((l) => l.contains('page cap')), hasLength(1));
    });
  });

  group('one booking', () {
    test('watchBooking reads it and refetches on booking:<id>; a booking the caller may not read is null', () async {
      var status = 'requested';
      final mock = MockApi({
        'GET /v1/bookings/b1': (_) => (200, _booking('b1', status: status)),
        'GET /v1/bookings/gone': (_) => (404, apiError('not_found')),
        'GET /v1/bookings/nope': (_) => (403, apiError('permission_denied')),
      });
      final repo = make(mock);
      final seen = <Booking?>[];
      final sub = repo.watchBooking('b1').listen(seen.add);
      await settle();
      expect(seen.single?.status, BookingStatus.requested);
      status = 'accepted';
      channel.emit(const ChangeEvent(topic: 'booking:b1', kind: 'changed'));
      await settle();
      expect(seen.last?.status, BookingStatus.accepted);
      await sub.cancel();
      expect(await repo.watchBooking('gone').first, isNull);
      expect(await repo.watchBooking('nope').first, isNull);
    });

    test('getBooking is null for not_found and permission_denied, throws for others', () async {
      final mock = MockApi({
        'GET /v1/bookings/b1': (_) => (200, _booking('b1')),
        'GET /v1/bookings/gone': (_) => (404, apiError('not_found')),
        'GET /v1/bookings/nope': (_) => (403, apiError('permission_denied')),
        'GET /v1/bookings/boom': (_) => (500, apiError('internal')),
      });
      final repo = make(mock);
      expect((await repo.getBooking('b1'))?.id, 'b1');
      expect(await repo.getBooking('gone'), isNull);
      expect(await repo.getBooking('nope'), isNull);
      await expectLater(repo.getBooking('boom'), throwsA(isA<BookingException>()));
    });

    test('contact: the snapshot, or null while locked, denied or absent', () async {
      final mock = MockApi({
        'GET /v1/bookings/b1/contact': (_) => (
          200,
          {'name': 'Lan', 'phone': '+84903000001', 'allowZalo': true, 'allowWhatsApp': false},
        ),
        'GET /v1/bookings/b2/contact': (_) => (403, apiError('contact_locked')),
        'GET /v1/bookings/b3/contact': (_) => (403, apiError('permission_denied')),
        'GET /v1/bookings/b4/contact': (_) => (404, apiError('not_found')),
      });
      final repo = make(mock);
      expect((await repo.watchBookingContact('b1').first)?.phone, '+84903000001');
      expect(await repo.watchBookingContact('b2').first, isNull);
      expect(await repo.watchBookingContact('b3').first, isNull);
      expect(await repo.watchBookingContact('b4').first, isNull);
      final sub = repo.watchBookingContact('b1').listen((_) {});
      expect(channel.listenersFor('booking:b1'), 1);
      await sub.cancel();
    });

    test('events and milestones', () async {
      final mock = MockApi({
        'GET /v1/bookings/b1/events': (_) => (
          200,
          {
            'items': [
              {'id': 'e1', 'status': 'requested', 'at': '2026-11-01T02:00:00.000Z'},
              {'id': 'e2', 'status': 'accepted', 'at': '2026-11-01T03:00:00.000Z', 'actorId': 'p1'},
            ],
          },
        ),
        'GET /v1/bookings/b1/milestones': (_) => (
          200,
          {
            'items': [
              {'kind': 'shoot', 'amount': 500000, 'status': 'held', 'releaseAfter': null, 'releasedAt': null},
              {'kind': 'delivery', 'amount': 500000, 'status': 'held', 'releaseAfter': null, 'releasedAt': null},
            ],
          },
        ),
      });
      final repo = make(mock);
      final events = await repo.watchEvents('b1').first;
      expect(events.map((e) => (e.id, e.bookingId, e.status)), [
        ('e1', 'b1', BookingStatus.requested),
        ('e2', 'b1', BookingStatus.accepted),
      ]);
      expect(events.last.actorId, 'p1');
      final ms = await repo.watchMilestones('b1').first;
      expect(ms?.shootAmount, 500000);
      expect(ms?.deliveryStatus, 'held');
      final sub = repo.watchEvents('b1').listen((_) {});
      final sub2 = repo.watchMilestones('b1').listen((_) {});
      expect(channel.listenersFor('booking:b1'), 2);
      await sub.cancel();
      await sub2.cancel();
    });
  });

  group('commands', () {
    test('createBooking posts the draft with an Idempotency-Key and reads the booking back', () async {
      final mock = MockApi({
        'POST /v1/bookings': (r) {
          expect(r.headers['idempotency-key'], matches(r'^[0-9A-Z]{26}$'));
          expect(jsonDecode(r.body), {
            'photographerId': 'p1',
            'serviceId': 's1',
            'day': '2026-12-01',
            'start': '09:00',
            'place': {'name': 'Hồ Gươm'},
            'addons': [
              {'addonId': 'a1', 'qty': 2},
            ],
            'expectedTotal': 1600000,
          });
          return (201, _booking('b9', status: 'draft'));
        },
      });
      final b = await make(mock).createBooking(
        photographerId: 'p1',
        serviceId: 's1',
        day: '2026-12-01',
        start: '09:00',
        place: const BookingPlace(name: 'Hồ Gươm'),
        addons: const [AddonPick('a1', 2)],
        expectedTotal: 1600000,
      );
      expect(b.id, 'b9');
      expect(b.status, BookingStatus.draft);
    });

    test('GET /v1/bookings/backup-candidates maps the items with their prices', () async {
      final mock = MockApi({
        'GET /v1/bookings/backup-candidates': (r) {
          expect(r.url.queryParameters, {
            'photographerId': 'p1',
            'serviceId': 's1',
            'day': '2026-12-01',
            'start': '09:00',
            'lat': '21.0285',
            'lng': '105.8542',
          });
          return (
            200,
            {
              'items': [
                {
                  'photographer': {
                    'id': 'p2',
                    'displayName': 'Bình',
                    'responseMinutes': 10,
                    'acceptanceRatePct': 95,
                  },
                  'serviceId': 's2',
                  'serviceName': 'Gói chân dung',
                  'price': 900000,
                },
                {
                  'photographer': {'id': 'p3', 'displayName': 'Cúc'},
                  'serviceId': 's3',
                  'serviceName': 'Gói cơ bản',
                  'price': 1000000,
                },
              ],
            },
          );
        },
      });
      final items = await make(mock).backupCandidates(
        photographerId: 'p1',
        serviceId: 's1',
        day: '2026-12-01',
        start: '09:00',
        lat: 21.0285,
        lng: 105.8542,
      );
      expect(items, hasLength(2));
      expect(items.first.photographer.id, 'p2');
      expect(items.first.photographer.acceptanceRatePct, 95);
      expect(items.first.serviceId, 's2');
      expect(items.first.serviceName, 'Gói chân dung');
      expect(items.first.price, 900000);
      expect(items.last.price, 1000000);
    });

    test('backup-candidates errors are the repository exception', () async {
      final mock = MockApi({
        'GET /v1/bookings/backup-candidates': (_) =>
            (404, apiError('not_found')),
      });
      await expectLater(
        make(mock).backupCandidates(
          photographerId: 'p1',
          serviceId: 's1',
          day: '2026-12-01',
          start: '09:00',
          lat: 21,
          lng: 105,
        ),
        throwsA(
          isA<BookingException>().having((e) => e.code, 'code', 'not_found'),
        ),
      );
    });

    test('a booking without a chat yet is fine: the chat arrives through watchBooking', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/transitions': (_) =>
            (200, _booking('b1', status: 'accepted')),
        'GET /v1/bookings/b1': (_) =>
            (200, _booking('b1', status: 'accepted', extra: {'chatId': 'c1'})),
      });
      final repo = make(mock);
      final after = await repo.transitionBooking(bookingId: 'b1', action: 'accept');
      expect(after.chatId, isNull);
      expect(mock.calls, ['POST /v1/bookings/b1/transitions']);
      expect((await repo.watchBooking('b1').first)?.chatId, 'c1');
    });

    test('transitionBooking posts action, reason and keepTickets', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/transitions': (r) {
          expect(r.headers['idempotency-key'], isNotNull);
          expect(jsonDecode(r.body), {
            'action': 'cancel',
            'reason': 'bận',
            'keepTickets': true,
          });
          return (200, _booking('b1', status: 'cancelled'));
        },
      });
      final b = await make(mock).transitionBooking(
        bookingId: 'b1',
        action: 'cancel',
        reason: 'bận',
        keepTickets: true,
      );
      expect(b.status, BookingStatus.cancelled);
    });

    test('answerShootHappened posts {happened} and returns the status', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/shoot-answer': (r) {
          expect(jsonDecode(r.body), {'happened': true});
          return (200, _booking('b1', status: 'shot'));
        },
      });
      expect(
        await make(mock).answerShootHappened('b1', happened: true),
        BookingStatus.shot,
      );
    });

    test('createPayment posts the method with an Idempotency-Key and returns the checkout', () async {
      final keys = <String?>[];
      final mock = MockApi({
        'POST /v1/bookings/b1/payments': (r) {
          keys.add(r.headers['idempotency-key']);
          expect(jsonDecode(r.body), {'method': 'bank_qr'});
          return (200, {'paymentId': 'pay1', 'checkout': _checkout()});
        },
      });
      final repo = make(mock);
      final c = await repo.createPayment(bookingId: 'b1', method: PayMethod.bankQr);
      await repo.createPayment(bookingId: 'b1', method: PayMethod.bankQr);
      expect(c.paymentId, 'pay1');
      expect(c.amount, 1000000);
      expect(keys[0], isNot(keys[1]), reason: 'a new QR is a new payment');
    });

    test('checkPayment reads paid and the booking', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/payments/check': (_) =>
            (200, {'paid': true, 'booking': _booking('b1')}),
        'POST /v1/bookings/b2/payments/check': (_) =>
            (200, {'paid': false, 'booking': null}),
      });
      final repo = make(mock);
      final a = await repo.checkPayment(bookingId: 'b1');
      expect(a.paid, isTrue);
      expect(a.booking?.id, 'b1');
      final b = await repo.checkPayment(bookingId: 'b2');
      expect(b.paid, isFalse);
      expect(b.booking, isNull);
    });

    test('confirmFakePayment posts the kind and returns the outcome', () async {
      final mock = MockApi({
        'POST /v1/payments/pay1/fake-confirm': (r) {
          expect(jsonDecode(r.body), {'kind': 'over'});
          return (200, {'outcome': 'paid_with_refund'});
        },
      });
      expect(
        await make(mock).confirmFakePayment(
          paymentId: 'pay1',
          kind: FakeTransferKind.over,
        ),
        'paid_with_refund',
      );
    });

    test('cancelLateDelivery posts with an Idempotency-Key and maps the booking and refundedAmount', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/delivery/cancel-late': (r) => (
          200,
          {
            'booking': _booking(
              'b1',
              status: 'cancelled',
              extra: {
                'deliveryCancel': {
                  'at': '2026-11-15T03:00:00.000Z',
                  'dueAt': '2026-11-13T03:00:00.000Z',
                  'refundedAmount': 900000,
                },
              },
            ),
          },
        ),
      });
      final b = await make(mock).cancelLateDelivery(bookingId: 'b1');
      expect(b.id, 'b1');
      expect(b.deliveryCancel!.refundedAmount, 900000);
      expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
    });

    test('cancelLateDelivery: 409 not_eligible is a BookingException', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/delivery/cancel-late': (_) =>
            (409, apiError('not_eligible')),
      });
      await expectLater(
        make(mock).cancelLateDelivery(bookingId: 'b1'),
        throwsA(isA<BookingException>().having((e) => e.code, 'code', 'not_eligible')),
      );
    });

    test('the studio calls hit their routes with the booking id in the path', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/assign': (r) {
          expect(jsonDecode(r.body), {
            'assigneeId': 'u2',
            'assigneeKind': 'collaborator',
            'agreedFee': 600000,
          });
          return (200, _booking('b1'));
        },
        'POST /v1/bookings/b1/change-request': (r) {
          expect(jsonDecode(r.body), {'note': 'đổi người'});
          return (200, _booking('b1'));
        },
        'POST /v1/bookings/b1/change-request/decline': (r) {
          expect(jsonDecode(r.body), {'reason': 'không đổi'});
          return (200, _booking('b1'));
        },
        'POST /v1/bookings/b1/assignment/return': (r) {
          expect(jsonDecode(r.body), {'reason': 'bận'});
          return (200, _booking('b1'));
        },
      });
      final repo = make(mock);
      await repo.assign('b1', 'u2', collaborator: true, agreedFee: 600000);
      await repo.requestChange('b1', note: 'đổi người');
      await repo.declineChange('b1', 'không đổi');
      await repo.returnAssignment('b1', reason: 'bận');
      expect(mock.calls.length, 4);
    });
  });

  group('errors', () {
    Future<Object?> failWith(int status, String code, {Map<String, Object?>? details}) async {
      final mock = MockApi({
        'POST /v1/bookings/b1/transitions': (_) => (
          status,
          {...apiError(code), 'details': ?details},
        ),
      });
      try {
        await make(mock).transitionBooking(bookingId: 'b1', action: 'accept');
      } catch (e) {
        return e;
      }
      return null;
    }

    test('the server code is the BookingException code; unknown codes are unknown', () async {
      const table = {
        (409, 'day_taken'): BookingErrorCode.dayTaken,
        (422, 'phone_required'): BookingErrorCode.phoneRequired,
        (409, 'price_changed'): BookingErrorCode.priceChanged,
        (403, 'not_eligible'): BookingErrorCode.notEligible,
        (403, 'permission_denied'): BookingErrorCode.permissionDenied,
        (404, 'not_found'): BookingErrorCode.notFound,
        (409, 'conflict'): BookingErrorCode.conflict,
        (409, 'payment_attempts_exceeded'): BookingErrorCode.paymentAttemptsExceeded,
        (409, 'addon_changed'): BookingErrorCode.addonChanged,
        (422, 'deadline_passed'): BookingErrorCode.deadlinePassed,
        (409, 'day_closed'): BookingErrorCode.dayClosed,
        (409, 'sold_out_day'): BookingErrorCode.soldOutDay,
        (409, 'a_code_from_the_future'): BookingErrorCode.unknown,
        (500, 'internal'): BookingErrorCode.unknown,
      };
      for (final MapEntry(key: (status, code), value: expected) in table.entries) {
        final e = await failWith(status, code);
        expect(e, isA<BookingException>(), reason: code);
        expect(codeOf(e!), expected, reason: code);
      }
    });

    test('the blamed field travels with the code', () async {
      final e = await failWith(403, 'not_eligible', details: {'field': 'delivered'});
      expect((e! as BookingException).field, 'delivered');
      expect(codeOf(e), BookingErrorCode.alreadyDelivered);
    });

    test('a dropped connection is network, a malformed answer is invalid_response', () async {
      final down = MockApi({
        'POST /v1/bookings/b1/transitions': (_) => throw http.ClientException('x'),
      });
      await expectLater(
        make(down).transitionBooking(bookingId: 'b1', action: 'accept'),
        throwsA(
          isA<BookingException>().having((e) => codeOf(e), 'code', BookingErrorCode.network),
        ),
      );
      final odd = MockApi({
        'POST /v1/bookings/b1/transitions': (_) => (200, {'id': 'b1'}),
      });
      await expectLater(
        make(odd).transitionBooking(bookingId: 'b1', action: 'accept'),
        throwsA(
          isA<BookingException>().having((e) => e.code, 'code', 'invalid_response'),
        ),
      );
    });
  });
}
