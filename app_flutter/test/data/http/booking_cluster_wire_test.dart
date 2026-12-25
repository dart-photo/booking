// test/data/http/booking_cluster_wire_test.dart
//
// Task 19 of be#54: the readers the first five HTTP repositories need besides
// Booking/Addon (Task 18): the booking contact, timeline event and milestones,
// price rules, availability days, passes and scan results, plus the request
// bodies. Required fields are strict (`malformed`), open strings lenient.
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/passes/pass_repository.dart';
import 'package:photobooking/data/pricing/day_pricing.dart' show Weekday;
import 'package:photobooking/data/pricing/price_rule_repository.dart';
import 'package:photobooking/data/pricing/price_rules.dart';

Matcher get _malformed => throwsA(
  isA<ApiException>().having((e) => e.code, 'code', ApiException.malformed),
);

void main() {
  group('BookingContact', () {
    Map<String, Object?> json() => {
      'name': 'Khách hợp đồng',
      'phone': '+84903000001',
      'allowZalo': true,
      'allowWhatsApp': false,
    };

    test('decodes to the snapshot', () {
      final c = bookingContactFromJson(json());
      expect(c.name, 'Khách hợp đồng');
      expect(c.phone, '+84903000001');
      expect(c.allowZalo, isTrue);
      expect(c.allowWhatsApp, isFalse);
      expect(c.redactedAt, isNull);
    });

    test('a missing or mistyped required field is malformed', () {
      for (final k in json().keys) {
        expect(
          () => bookingContactFromJson({...json()}..remove(k)),
          _malformed,
          reason: k,
        );
      }
      expect(() => bookingContactFromJson({...json(), 'phone': 5}), _malformed);
      expect(() => bookingContactFromJson('x'), _malformed);
    });
  });

  group('BookingEvent', () {
    test('decodes with the booking id of the call', () {
      final e = bookingEventFromJson({
        'id': 'e1',
        'status': 'revision_requested',
        'at': '2026-11-02T03:04:05.000Z',
        'actorId': 'u1',
      }, 'b1');
      expect(e.id, 'e1');
      expect(e.bookingId, 'b1');
      expect(e.status, BookingStatus.revisionRequested);
      expect(e.at, DateTime.utc(2026, 11, 2, 3, 4, 5));
      expect(e.actorId, 'u1');
    });

    test('actorId is optional; unknown status or bad instant is malformed', () {
      final ok = {'id': 'e1', 'status': 'draft', 'at': '2026-11-02T00:00:00Z'};
      expect(bookingEventFromJson(ok, 'b1').actorId, isNull);
      expect(
        () => bookingEventFromJson({...ok, 'status': 'flying'}, 'b1'),
        _malformed,
      );
      expect(
        () => bookingEventFromJson({...ok, 'at': '2026-11-02'}, 'b1'),
        _malformed,
      );
      expect(
        () => bookingEventFromJson({...ok}..remove('id'), 'b1'),
        _malformed,
      );
    });
  });

  group('Milestones', () {
    Map<String, Object?> m(String kind, int amount, String status) => {
      'kind': kind,
      'amount': amount,
      'status': status,
      'releaseAfter': null,
      'releasedAt': null,
    };

    test('shoot and delivery make the read model; none makes null', () {
      final ms = bookingMilestonesFromJson({
        'items': [m('delivery', 350000, 'held'), m('shoot', 350000, 'released')],
      });
      expect(ms!.shootAmount, 350000);
      expect(ms.deliveryAmount, 350000);
      expect(ms.shootStatus, 'released');
      expect(ms.deliveryStatus, 'held');
      expect(bookingMilestonesFromJson({'items': <Object?>[]}), isNull);
    });

    test('one kind alone, an unknown kind or a bad amount is malformed', () {
      expect(
        () => bookingMilestonesFromJson({
          'items': [m('shoot', 1, 'held')],
        }),
        _malformed,
      );
      expect(
        () => bookingMilestonesFromJson({
          'items': [m('shoot', 1, 'held'), m('other', 1, 'held')],
        }),
        _malformed,
      );
      expect(
        () => bookingMilestonesFromJson({
          'items': [
            m('shoot', 1, 'held'),
            {...m('delivery', 1, 'held'), 'amount': 'x'},
          ],
        }),
        _malformed,
      );
      expect(() => bookingMilestonesFromJson({}), _malformed);
    });

    test('the status is an open string', () {
      final ms = bookingMilestonesFromJson({
        'items': [m('shoot', 1, 'brand_new'), m('delivery', 2, 'held')],
      });
      expect(ms!.shootStatus, 'brand_new');
    });
  });

  group('PriceRule', () {
    test('a weekly rule with an exception and a dropped day', () {
      final r = priceRuleFromJson({
        'id': 'r1',
        'serviceId': 's1',
        'price': 1800000,
        'name': 'Cuối tuần',
        'repeat': 'weekly',
        'weekdays': ['sat', 'sun'],
        'exceptions': {'2026-11-15': 1500000, '2026-11-22': null},
        'start': '2026-10-01',
      });
      expect(r.repeat, PriceRepeat.weekly);
      expect(r.weekdays, {Weekday.sat, Weekday.sun});
      expect(r.exceptions, {'2026-11-15': 1500000, '2026-11-22': null});
      expect(r.start, '2026-10-01');
      expect(r.name, 'Cuối tuần');
    });

    test('a one-off range', () {
      final r = priceRuleFromJson({
        'id': 'r2',
        'serviceId': 's1',
        'price': 2000000,
        'repeat': 'none',
        'from': '2026-12-24',
        'to': '2026-12-26',
      });
      expect(r.repeat, PriceRepeat.none);
      expect(r.from, '2026-12-24');
    });

    test('a rule the model cannot hold is malformed', () {
      expect(
        () => priceRuleFromJson({
          'id': 'r1',
          'serviceId': 's1',
          'price': 1,
          'repeat': 'sometimes',
        }),
        _malformed,
      );
      expect(
        () => priceRuleFromJson({
          'id': 'r1',
          'serviceId': 's1',
          'price': 1,
          'repeat': 'weekly',
        }),
        _malformed,
        reason: 'weekly needs weekdays',
      );
      expect(() => priceRuleFromJson({'id': 'r1'}), _malformed);
    });
  });

  group('AvailabilityDay', () {
    test('maps the states like the Firestore reader', () {
      DayState of(String s) =>
          availabilityDayFromJson({'day': '2026-11-12', 'state': s}).state;
      expect(of('off'), DayState.off);
      expect(of('pending'), DayState.pending);
      expect(of('booked'), DayState.booked);
      expect(of('full'), DayState.full);
      // an open spot schedule blocks the day and keeps its server state
      final spot = availabilityDayFromJson({
        'day': '2026-11-12',
        'state': 'spot',
        'scheduleId': 'sch1',
      });
      expect(spot.state, DayState.booked);
      expect(spot.rawState, 'spot');
      expect(spot.scheduleId, 'sch1');
      expect(spot.day, DateTime.utc(2026, 11, 12));
      // Without `scheduleIds` the one schedule is all that is known.
      expect(spot.heldBy, ['sch1']);
      final two = availabilityDayFromJson({
        'day': '2026-11-12',
        'state': 'spot',
        'scheduleId': 'sch1',
        'scheduleIds': ['sch1', 'sch2'],
      });
      expect(two.heldBy, ['sch1', 'sch2']);
    });

    test('owner fields come through; a bad day or missing state is malformed', () {
      final d = availabilityDayFromJson({
        'day': '2026-11-12',
        'state': 'booked',
        'bookingId': 'b1',
      });
      expect(d.bookingId, 'b1');
      expect(
        () => availabilityDayFromJson({'day': '2026-13-45', 'state': 'off'}),
        _malformed,
      );
      expect(() => availabilityDayFromJson({'day': '2026-11-12'}), _malformed);
    });
  });

  group('Pass', () {
    Map<String, Object?> view() => {
      'code': 'K8M2P4R7',
      'day': '2026-12-12',
      'bookingId': null,
      'eventId': 'e1',
      'registrationIds': ['r1'],
      'createdAt': '2026-11-01T00:00:00.000Z',
    };

    test('the code of a pass view, 8 characters whichever way the API shows it', () {
      expect(passCodeFromJson(view()), 'K8M2P4R7');
      expect(passCodeFromJson({...view(), 'code': 'VE-K8M2-P4R7'}), 'K8M2P4R7');
      // a legacy ticket code of another shape stays as sent
      expect(passCodeFromJson({...view(), 'code': 'VE-ABCD-1203'}), 'VE-ABCD-1203');
    });

    test('a view without a code, or not an object, is malformed', () {
      expect(() => passCodeFromJson({...view()}..remove('code')), _malformed);
      expect(() => passCodeFromJson({...view(), 'code': ''}), _malformed);
      expect(() => passCodeFromJson(null), _malformed);
    });

    test('a scan result with a booking, tickets and a waiver', () {
      final r = scanResultFromJson({
        'booking': {'id': 'b1', 'customerName': 'Lan'},
        'registrations': [
          {'id': 'r1', 'eventTitle': 'Vé', 'quantity': 2, 'kind': 'entry'},
          {'id': 'r2', 'eventTitle': 'Sự kiện', 'quantity': 1, 'kind': 'event'},
          {'id': 'r3', 'eventTitle': 'Cổng', 'quantity': 1, 'kind': 'venue_gate'},
        ],
        'waived': {'bookingId': 'b1', 'count': 3},
        'todayCount': 12,
      });
      expect(r.booking?.customerName, 'Lan');
      expect([for (final x in r.registrations) x.kind], [
        ScanKind.entry,
        ScanKind.event,
        ScanKind.venueGate,
      ]);
      expect(r.waivedCount, 3);
      expect(r.todayCount, 12);
      expect(r.gateCount, 3 + 2 + 1);
    });

    test('null blocks read as none; a missing key or unknown kind is malformed', () {
      final r = scanResultFromJson({
        'booking': null,
        'registrations': <Object?>[],
        'waived': null,
        'todayCount': null,
      });
      expect(r.booking, isNull);
      expect(r.waivedCount, 0);
      expect(r.todayCount, isNull);
      expect(() => scanResultFromJson({'booking': null}), _malformed);
      expect(
        () => scanResultFromJson({
          'booking': null,
          'registrations': [
            {'id': 'r', 'eventTitle': 't', 'quantity': 1, 'kind': 'vip'},
          ],
          'waived': null,
          'todayCount': null,
        }),
        _malformed,
      );
    });
  });

  group('checkout', () {
    test('the checkout of a payment decodes', () {
      final c = checkoutFromJson({
        'paymentId': 'p1',
        'method': 'bank_qr',
        'amount': 1000000,
        'expiresAt': '2026-11-01T03:15:00.000Z',
        'transferCode': 'PB ABC123',
        'attempt': 1,
      });
      expect(c.paymentId, 'p1');
      expect(c.attempt, 1);
      expect(() => checkoutFromJson({'paymentId': 'p1'}), _malformed);
    });
  });

  group('request bodies', () {
    test('createBooking sends the picks, the places and the staleness check', () {
      expect(
        createBookingBody(
          photographerId: 'p1',
          serviceId: 's1',
          day: '2026-12-01',
          start: '09:00',
          place: const BookingPlace(name: 'A', lat: 1.5, lng: 2.5),
          note: 'n',
          expectedPrice: 1000000,
          addons: const [],
          pickup: const BookingPlace(name: 'B'),
          expectedTotal: 1100000,
          spotScheduleId: 'sch',
          slotOfferId: 'off',
          entry: const BookingEntryRequest(
            eventId: 'e1',
            visitDay: '2026-12-01',
            items: [],
          ),
        ),
        {
          'photographerId': 'p1',
          'serviceId': 's1',
          'day': '2026-12-01',
          'start': '09:00',
          'place': {
            'name': 'A',
            'point': {'lat': 1.5, 'lng': 2.5},
          },
          'note': 'n',
          'expectedPrice': 1000000,
          'pickup': {'name': 'B'},
          'expectedTotal': 1100000,
          'spotScheduleId': 'sch',
          'slotOfferId': 'off',
          'entry': {'eventId': 'e1', 'visitDay': '2026-12-01', 'items': <Object?>[]},
        },
      );
      expect(
        createBookingBody(
          photographerId: 'p1',
          serviceId: 's1',
          day: '2026-12-01',
          start: '09:00',
          place: const BookingPlace(name: 'A'),
          addons: const [],
        ).keys,
        ['photographerId', 'serviceId', 'day', 'start', 'place'],
      );
    });

    test('transition sends action, reason and keepTickets only when set', () {
      expect(transitionBookingBody('accept'), {'action': 'accept'});
      expect(
        transitionBookingBody('cancel', reason: 'x', keepTickets: true),
        {'action': 'cancel', 'reason': 'x', 'keepTickets': true},
      );
    });

    test('assign sends the collaborator kind and fee', () {
      expect(assignBookingBody('u2'), {'assigneeId': 'u2'});
      expect(
        assignBookingBody('u2', collaborator: true, agreedFee: 600000),
        {'assigneeId': 'u2', 'assigneeKind': 'collaborator', 'agreedFee': 600000},
      );
    });

    test('a day exception is {mode, price?}', () {
      expect(priceExceptionBody(const PriceException.custom(1500000)), {
        'mode': 'price',
        'price': 1500000,
      });
      expect(priceExceptionBody(const PriceException.skip()), {'mode': 'skip'});
      expect(priceExceptionBody(const PriceException.clear()), {
        'mode': 'clear',
      });
    });
  });

  test('every Booking error code the server uses maps, an unknown one is unknown', () {
    const codes = {
      'day_taken': BookingErrorCode.dayTaken,
      'phone_required': BookingErrorCode.phoneRequired,
      'price_changed': BookingErrorCode.priceChanged,
      'permission_denied': BookingErrorCode.permissionDenied,
      'conflict': BookingErrorCode.conflict,
      'brand_new_code': BookingErrorCode.unknown,
    };
    for (final MapEntry(:key, :value) in codes.entries) {
      expect(bookingErrorOf(BookingException(key)), value, reason: key);
    }
  });
}
