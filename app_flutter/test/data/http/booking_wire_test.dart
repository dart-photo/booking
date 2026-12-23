// test/data/http/booking_wire_test.dart
//
// Task 18 of be#54: the booking cluster's models carry no Firestore type and
// map to and from the wire shapes of the API contract (snapshot in
// test/data/contracts/openapi.yaml, schemas Booking, Addon, StudioRelation and
// Organizer). The golden JSON below is checked against that snapshot, so it
// cannot drift from the contract; its ids come from contract-world.json.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/addons/service_addon.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/studio/studio_relation.dart';
import 'package:yaml/yaml.dart';

final _world =
    jsonDecode(File('test/data/contracts/contract-world.json').readAsStringSync())
        as Map<String, dynamic>;
final _doc =
    loadYaml(File('test/data/contracts/openapi.yaml').readAsStringSync())
        as YamlMap;
final _schemas = (_doc['components'] as YamlMap)['schemas'] as YamlMap;

/// Checks [value] against the contract schema [node]: unknown properties,
/// missing required ones, JSON types and enum codes.
void _conforms(Object? value, Object? node, String at) {
  var n = node! as Map;
  if (n.containsKey(r'$ref')) {
    return _conforms(value, _schemas[(n[r'$ref'] as String).split('/').last], at);
  }
  if (n['allOf'] case final List all) {
    return _conforms(value, all.single, at);
  }
  if (value == null) {
    expect(n['nullable'], isTrue, reason: '$at is null but not nullable');
    return;
  }
  final enums = n['enum'] as YamlList?;
  if (enums != null) expect(enums, contains(value), reason: at);
  switch (n['type']) {
    case 'object':
      final m = value as Map;
      final props = (n['properties'] as Map?) ?? const {};
      for (final r in (n['required'] as YamlList?) ?? const []) {
        expect(m.containsKey(r), isTrue, reason: '$at.$r is required');
      }
      for (final MapEntry(:key, :value) in m.entries) {
        if (props.containsKey(key)) {
          _conforms(value, props[key], '$at.$key');
        } else {
          final extra = n['additionalProperties'];
          expect(extra == true || extra is Map, isTrue,
              reason: '$at.$key is not in the schema');
          if (extra is Map) _conforms(value, extra, '$at.$key');
        }
      }
    case 'array':
      for (final (i, v) in (value as List).indexed) {
        _conforms(v, n['items'], '$at[$i]');
      }
    case 'string':
      expect(value, isA<String>(), reason: at);
      if (n['format'] == 'date-time') {
        expect(value as String, matches(r'^\d{4}-\d\d-\d\dT.*Z$'), reason: at);
      }
    case 'integer':
      expect(value, isA<int>(), reason: at);
    case 'number':
      expect(value, isA<num>(), reason: at);
    case 'boolean':
      expect(value, isA<bool>(), reason: at);
  }
}

void _golden(Object? json, String schema) =>
    _conforms(json, {r'$ref': '#/components/schemas/$schema'}, schema);

Map<String, dynamic> get _booking => _world['booking'] as Map<String, dynamic>;

/// A customer's view of an accepted booking with add-ons, an entry ticket and
/// the checkout of its payment; every optional block present.
Map<String, Object?> _customerBooking() => {
  'id': 'ctr_b_accepted_addons',
  'customerId': _world['customer'],
  'photographerId': 'ctr_photographer',
  'serviceId': 'ctr_photographer_service',
  'serviceSnapshot': {
    'name': 'Chụp ảnh cưới',
    'price': 1800000,
    'priceKind': 'rule',
    'ruleName': 'Cuối tuần',
    'durationMinutes': 120,
  },
  'day': '2026-11-08',
  'start': '09:00',
  'end': '11:00',
  'place': {
    'name': 'Bãi đá sông Hồng',
    'point': {'lat': 21.0611, 'lng': 105.8505},
  },
  'note': 'Mang theo váy đỏ',
  'addons': [
    {
      'addonId': 'ctr_addon_car',
      'kind': 'transport',
      'name': 'Xe đưa đón',
      'unit': 'per_booking',
      'unitPrice': 300000,
      'qty': 1,
      'amount': 300000,
    },
    {
      'addonId': 'ctr_addon_retouch',
      'kind': 'retouch',
      'name': 'Chỉnh sửa thêm',
      'unit': 'per_item',
      'unitPrice': 20000,
      'qty': 5,
      'amount': 100000,
    },
  ],
  'pickup': {'name': 'Số 1 Tràng Tiền'},
  'status': 'revision_requested',
  'deposit': 2200000,
  'remaining': 0,
  'escrowStatus': 'partially_refunded',
  'depositRefunded': 500000,
  'depositPaidAt': '2026-11-01T03:00:00.000Z',
  'depositRefundedAt': '2026-11-02T03:00:00.000Z',
  'refundAccountNeeded': true,
  'acceptDeadline': '2026-11-02T03:00:00.000Z',
  'cancel': {
    'by': 'studio_fault',
    'reason': 'Studio chưa phân công',
    'at': '2026-11-03T03:00:00.000Z',
    'refundPercent': 100,
  },
  'completedAt': '2026-11-20T03:00:00.000Z',
  'reviewedAt': '2026-11-21T03:00:00.000Z',
  'disputeId': 'ctr_dispute_1',
  'chatId': 'ctr_chat_1',
  'source': 'spot_slot',
  'spotId': 'ctr_spot_bai_da',
  'spotScheduleId': 'ctr_schedule_1',
  'slotOfferId': 'ctr_offer_1',
  'entry': {
    'eventId': 'ctr_event_entry',
    'visitDay': '2026-12-12',
    'items': [
      {'ticketTypeId': 'adult', 'name': 'Người lớn', 'price': 70000, 'qty': 2},
    ],
    'providerTicket': true,
    'waived': {'provider': false, 'guests': true},
    'waivedGuests': 1,
    'amount': 140000,
    'registrationId': 'ctr_reg_entry',
  },
  'groupId': 'ctr_group_1',
  'passCode4': 'K8M2',
  'checkedInAt': '2026-11-08T01:30:00.000Z',
  'shootQuestionAt': '2026-11-08T05:00:00.000Z',
  'shootQuestionUntil': '2026-11-09T05:00:00.000Z',
  'shootDeniedAt': '2026-11-09T06:00:00.000Z',
  'checkout': {
    'paymentId': 'ctr_pay_1',
    'method': 'bank_qr',
    'amount': 2340000,
    'expiresAt': '2026-11-01T03:15:00.000Z',
    'transferCode': 'PB ABC123',
    'attempt': 2,
    'qrPayload': '000201',
    'bankName': 'Vietcombank',
    'accountMasked': '••••1234',
    'payUrl': 'https://pay.example/1',
    'bankAppsUrl': 'https://bank.example/open',
  },
  'payableUntil': '2026-11-01T03:15:00.000Z',
  'revisionsIncluded': 2,
  'deliveryDays': 5,
  'deliveryCancel': {
    'at': '2026-11-15T03:00:00.000Z',
    'dueAt': '2026-11-13T03:00:00.000Z',
    'refundedAmount': 900000,
  },
  'revisionsUsed': 1,
  'revisionsGranted': 1,
  'deliveryRound': 2,
  'shotAt': '2026-11-08T04:00:00.000Z',
  'deliveredAt': '2026-11-12T04:00:00.000Z',
  'approvedAt': '2026-11-14T04:00:00.000Z',
  'checkUntil': '2026-11-16T04:00:00.000Z',
  'autoApproveAt': '2026-11-17T04:00:00.000Z',
  'autoApproveNoticeAt': '2026-11-16T04:00:00.000Z',
  'samplesPurged': true,
  'jobId': 'ctr_job_1',
  'quoteId': 'ctr_quote_1',
  'version': 7,
  'createdAt': '2026-11-01T02:00:00.000Z',
  'updatedAt': '2026-11-21T02:00:00.000Z',
};

/// The studio's view of a booking whose collaborator offer waits for an
/// answer, with the whole assignment log, a change request and a fault.
Map<String, Object?> _studioBooking() => {
  'id': (_booking['studioBooking'] as Map)['id'],
  'customerId': _world['customer'],
  'photographerId': _booking['studio'],
  'serviceId': 'ctr_studio_service',
  'serviceSnapshot': {
    'name': 'Chụp gia đình',
    'price': 2000000,
    'priceKind': 'base',
    'durationMinutes': 90,
  },
  'day': (_booking['studioBooking'] as Map)['day'],
  'start': '08:00',
  'end': '09:30',
  'place': {'name': 'Studio Cúc'},
  'addons': <Object?>[],
  'status': 'accepted',
  'deposit': 2000000,
  'remaining': 0,
  'refundAccountNeeded': false,
  'revisionsIncluded': 1,
  'deliveryDays': 7,
  'revisionsUsed': 0,
  'revisionsGranted': 0,
  'deliveryRound': 0,
  'samplesPurged': false,
  'version': 3,
  'createdAt': '2026-11-01T02:00:00.000Z',
  'updatedAt': '2026-11-02T02:00:00.000Z',
  'isStudio': true,
  'assigneeId': _booking['collaborator'],
  'assigneeKind': 'collaborator',
  'assigneeAccepted': false,
  'assignStatus': 'unassigned',
  'assignDeadline': '2026-11-09T20:00:00.000Z',
  'assignOverdue': true,
  'assignedAt': '2026-11-03T02:00:00.000Z',
  'assignments': [
    {
      'assigneeId': _booking['member'],
      'assigneeKind': 'member',
      'at': '2026-11-02T04:00:00.000Z',
      'by': _booking['studio'],
      'reason': 'Bận',
      'late': false,
    },
    {
      'assigneeId': _booking['collaborator'],
      'assigneeKind': 'collaborator',
      'at': '2026-11-03T02:00:00.000Z',
      'by': _booking['studio'],
      'late': true,
      'offerExpiresAt': '2026-11-03T08:00:00.000Z',
      'acceptedAt': '2026-11-03T03:00:00.000Z',
      'declinedAt': '2026-11-03T04:00:00.000Z',
    },
  ],
  'changeRequest': {
    'at': '2026-11-04T02:00:00.000Z',
    'note': 'Đổi người khác',
    'respondBy': '2026-11-05T02:00:00.000Z',
    'status': 'declined',
    'declineReason': 'Không còn ai rảnh',
    'answeredAt': '2026-11-04T08:00:00.000Z',
  },
  'studioFault': {'kind': 'change_declined', 'at': '2026-11-04T08:00:00.000Z'},
  'assignmentReturned': {'at': '2026-11-06T02:00:00.000Z', 'reason': 'Ốm'},
};

Map<String, Object?> _requiredOnly() => {
  'id': 'b1',
  'customerId': 'c1',
  'photographerId': 'p1',
  'serviceId': 's1',
  'serviceSnapshot': {'name': 'Gói', 'price': 1000000, 'durationMinutes': 60},
  'day': '2026-11-02',
  'start': '09:00',
  'end': '10:00',
  'place': {'name': 'Hồ Gươm'},
  'status': 'requested',
  'deposit': 1000000,
  'remaining': 0,
  'version': 1,
  'createdAt': '2026-11-01T02:00:00.000Z',
  'updatedAt': '2026-11-01T02:00:00.000Z',
};

DateTime _vnStart(String day, String start) {
  final d = DateTime.parse(day);
  final t = start.split(':');
  return fromVnWallClock(
    DateTime.utc(d.year, d.month, d.day, int.parse(t[0]), int.parse(t[1])),
  );
}

void main() {
  group('the golden JSON is the contract', () {
    test('each golden object conforms to its schema in the snapshot', () {
      _golden(_customerBooking(), 'Booking');
      _golden(_studioBooking(), 'Booking');
      _golden(_requiredOnly(), 'Booking');
    });
  });

  group('Booking', () {
    test('the customer booking decodes to the model and encodes back equal', () {
      final json = _customerBooking();
      final b = bookingFromJson(json);
      expect(b.id, 'ctr_b_accepted_addons');
      expect(b.status, BookingStatus.revisionRequested);
      expect(b.serviceSnapshot.priceKind, PriceKind.rule);
      expect(b.place.lat, 21.0611);
      expect(b.pickup?.lat, isNull);
      expect(b.addons.map((l) => l.kind), [AddonKind.transport, AddonKind.retouch]);
      expect(b.addons.first.unit, AddonUnit.perBooking);
      expect(b.totalVnd, 1800000 + 300000 + 100000);
      expect(b.escrowStatus, EscrowStatus.partiallyRefunded);
      expect(b.depositPaidAt, DateTime.utc(2026, 11, 1, 3));
      expect(b.cancel?.by, 'studio_fault');
      expect(b.entry?.items.single.ticketTypeId, 'adult');
      expect(b.entry?.waivedGuests, isTrue);
      expect(b.entry?.waivedGuestCount, 1);
      expect(b.checkout?.method, PayMethod.bankQr);
      expect(b.checkout?.attempt, 2);
      expect(b.payableUntil, DateTime.utc(2026, 11, 1, 3, 15));
      expect(b.studio, isNull);
      expect(bookingToJson(b), json);
    });

    test('the studio booking carries the studio part and encodes back equal',
        () {
      final json = _studioBooking();
      final b = bookingFromJson(json);
      final s = b.studio!;
      expect(s.hasPendingOffer, isTrue);
      expect(s.assignOverdue, isTrue);
      expect(s.assignments, hasLength(2));
      expect(s.assignments.last.late, isTrue);
      expect(s.assignments.last.declinedAt, DateTime.utc(2026, 11, 3, 4));
      expect(s.changeRequest?.status, ChangeRequestStatus.declined);
      expect(s.studioFault?.kind, StudioFaultKind.changeDeclined);
      expect(s.returnedAt, DateTime.utc(2026, 11, 6, 2));
      expect(s.returnReason, 'Ốm');
      expect(studioBookingFromJson(json)!.assignDeadline, s.assignDeadline);
      expect(bookingToJson(b), json);
    });

    test('a booking with required fields only gets the model defaults', () {
      final b = bookingFromJson(_requiredOnly());
      expect(b.addons, isEmpty);
      expect(b.pickup, isNull);
      expect(b.escrowStatus, isNull);
      expect(b.checkout, isNull);
      expect(b.entry, isNull);
      expect(b.studio, isNull);
      expect(b.deliveryDays, 7);
      expect(b.revisionsIncluded, 1);
      expect(b.refundAccountNeeded, isFalse);
      expect(b.samplesPurged, isFalse);
      expect(studioBookingFromJson(_requiredOnly()), isNull);
    });

    test('bookingFromJson reads backups and forwardCount (defaults [] / 0)', () {
      final plain = bookingFromJson(_requiredOnly());
      expect(plain.backups, isEmpty);
      expect(plain.forwardCount, 0);
      expect(bookingToJson(plain).containsKey('backups'), isFalse);
      expect(bookingToJson(plain).containsKey('forwardCount'), isFalse);

      final json = {
        ..._requiredOnly(),
        'backups': [
          {'photographerId': 'ctr_photographer_zalo', 'serviceId': 'sz', 'price': 900000},
          {'photographerId': 'ctr_photographer_cantho', 'serviceId': 'sc', 'price': 1000000},
        ],
        'forwardCount': 1,
      };
      _golden(json, 'Booking');
      final b = bookingFromJson(json);
      expect(b.backups, const [
        BookingBackup(photographerId: 'ctr_photographer_zalo', serviceId: 'sz', price: 900000),
        BookingBackup(photographerId: 'ctr_photographer_cantho', serviceId: 'sc', price: 1000000),
      ]);
      expect(b.forwardCount, 1);
      final back = bookingToJson(b);
      expect(back['backups'], json['backups']);
      expect(back['forwardCount'], 1);
    });

    test('createBookingBody sends backups only when chosen', () {
      Map<String, Object?> body({
        List<({String photographerId, String serviceId})> backups = const [],
      }) => createBookingBody(
        photographerId: 'p1',
        serviceId: 's1',
        day: '2026-12-01',
        start: '09:00',
        place: const BookingPlace(name: 'A'),
        backups: backups,
      );
      expect(body().containsKey('backups'), isFalse);
      final chosen = body(
        backups: const [
          (photographerId: 'p2', serviceId: 's2'),
          (photographerId: 'p3', serviceId: 's3'),
        ],
      );
      expect(chosen['backups'], [
        {'photographerId': 'p2', 'serviceId': 's2'},
        {'photographerId': 'p3', 'serviceId': 's3'},
      ]);
      _golden(chosen, 'CreateBookingRequest');
    });

    test('deposit, remaining and the refund fields may be absent', () {
      final json = _requiredOnly()
        ..remove('deposit')
        ..remove('remaining');
      final b = bookingFromJson(json);
      expect(b.deposit, 0);
      expect(b.remaining, 1000000);
      expect(b.escrowStatus, isNull);
      expect(b.depositRefunded, isNull);
    });

    test('an unknown escrowStatus reads as null, an unknown status stays malformed',
        () {
      expect(
        bookingFromJson({..._requiredOnly(), 'escrowStatus': 'frozen'})
            .escrowStatus,
        isNull,
      );
      expect(
        bookingFromJson({..._requiredOnly(), 'escrowStatus': 'held'})
            .escrowStatus,
        EscrowStatus.held,
      );
      expect(
        () => bookingFromJson({..._requiredOnly(), 'status': 'teleported'}),
        throwsA(isA<ApiException>()),
      );
    });

    test('null in a nullable field reads as absent', () {
      final b = bookingFromJson({
        ..._requiredOnly(),
        'disputeId': null,
        'deliveryCancel': null,
        'autoApproveNoticeAt': null,
        'assigneeId': null,
      });
      expect(b.disputeId, isNull);
      expect(b.deliveryCancel, isNull);
    });

    test('a malformed time raises ApiException.malformed', () {
      for (final bad in <Map<String, Object?>>[
        {..._requiredOnly(), 'createdAt': 'yesterday'},
        {..._requiredOnly(), 'updatedAt': 12345},
        {..._requiredOnly(), 'shotAt': '2026-13-45T00:00:00Z'},
        {
          ..._customerBooking(),
          'cancel': {
            'by': 'customer',
            'at': 'soon',
            'refundPercent': 0,
          },
        },
      ]) {
        expect(
          () => bookingFromJson(bad),
          throwsA(
            isA<ApiException>().having(
              (e) => e.code,
              'code',
              ApiException.malformed,
            ),
          ),
        );
      }
    });

    test('a missing required field or a wrong type is malformed', () {
      for (final key in _requiredOnly().keys) {
        if (key == 'deposit' || key == 'remaining') continue;
        expect(
          () => bookingFromJson(_requiredOnly()..remove(key)),
          throwsA(isA<ApiException>()),
          reason: key,
        );
      }
      for (final bad in <Map<String, Object?>>[
        {..._requiredOnly(), 'status': 'teleported'},
        {..._requiredOnly(), 'version': '1'},
        {..._requiredOnly(), 'place': 'Hồ Gươm'},
        {
          ..._requiredOnly(),
          'serviceSnapshot': {'name': 'x', 'price': 'free', 'durationMinutes': 1},
        },
        {
          ..._requiredOnly(),
          'addons': [
            {'addonId': 'a', 'kind': 'spa', 'name': 'x', 'unit': 'per_item',
             'unitPrice': 1, 'qty': 1, 'amount': 1},
          ],
        },
      ]) {
        expect(
          () => bookingFromJson(bad),
          throwsA(isA<ApiException>()),
          reason: '$bad',
        );
      }
      expect(() => bookingFromJson('x'), throwsA(isA<ApiException>()));
      expect(() => bookingFromJson(null), throwsA(isA<ApiException>()));
    });
  });

  group('Booking, optional studio deadline', () {
    test('a studio booking without assignDeadline reads the start as deadline', () {
      final json = _studioBooking();
      final start = _vnStart(json['day']! as String, json['start']! as String);
      for (final noDeadline in [
        ({...json}..remove('assignDeadline')),
        {...json, 'assignDeadline': null},
      ]) {
        final b = bookingFromJson(noDeadline);
        expect(b.studio, isNotNull);
        expect(b.studio!.assignDeadline, start);
        expect(studioBookingFromJson(noDeadline)!.assignDeadline, start);
      }
      // a deadline that is sent still wins
      expect(
        bookingFromJson(json).studio!.assignDeadline,
        DateTime.utc(2026, 11, 9, 20),
      );
    });
  });

  group('Addon', () {
    test('the add-ons of the contract world decode', () {
      final seeds = (_booking['addons'] as List).cast<Map<String, dynamic>>();
      expect(seeds, isNotEmpty);
      for (final seed in seeds) {
        final json = {
          ...seed,
          'active': true,
          'createdAt': '2026-10-01T00:00:00.000Z',
          'updatedAt': '2026-10-02T00:00:00.000Z',
        };
        _golden(json, 'Addon');
        final a = addonFromJson(json);
        expect(a.id, seed['id']);
        expect(a.providerId, seed['providerId']);
        expect(a.kind.name, seed['kind']);
        expect(a.unit.code, seed['unit']);
        expect(a.price, seed['price']);
        expect(a.maxQty, seed['maxQty']);
        expect(a.serviceIds, seed['serviceIds']);
        expect(a.description, isNull);
        expect(a.updatedAt, DateTime.utc(2026, 10, 2));
      }
    });

    test('description is kept; an unknown kind or a bad time is malformed', () {
      final seed = (_booking['addons'] as List).first as Map<String, dynamic>;
      final json = {
        ...seed,
        'description': 'Có tóc',
        'active': false,
        'createdAt': '2026-10-01T00:00:00.000Z',
        'updatedAt': '2026-10-02T00:00:00.000Z',
      };
      expect(addonFromJson(json).description, 'Có tóc');
      expect(addonFromJson(json).active, isFalse);
      expect(() => addonFromJson({...json, 'kind': 'spa'}),
          throwsA(isA<ApiException>()));
      expect(() => addonFromJson({...json, 'unit': 'per_hour'}),
          throwsA(isA<ApiException>()));
      expect(() => addonFromJson({...json, 'createdAt': 'then'}),
          throwsA(isA<ApiException>()));
      expect(() => addonFromJson({...json}..remove('price')),
          throwsA(isA<ApiException>()));
    });
  });

  group('StudioRelation', () {
    Map<String, Object?> relation() => {
      'id': 'ctr_studio_ctr_photographer',
      'studioId': _booking['studio'],
      'memberId': _booking['member'],
      'status': 'active',
      'initiatedBy': 'member',
      'createdAt': '2026-10-01T00:00:00.000Z',
      'expiresAt': '2026-10-08T00:00:00.000Z',
      'respondedAt': '2026-10-02T00:00:00.000Z',
      'joinedAt': '2026-10-02T00:00:00.000Z',
      'endedAt': null,
      'endedBy': null,
      'studioName': 'Cúc Studio',
      'studioAvatarUrl': null,
      'memberName': 'An',
      'memberAvatarUrl': 'https://img.example/an.jpg',
    };

    test('decodes every field the model keeps', () {
      _golden(relation(), 'StudioRelation');
      final r = studioRelationFromJson(relation());
      expect(r.id, 'ctr_studio_ctr_photographer');
      expect(r.status, RelationStatus.active);
      expect(r.initiatedBy, RelationInitiator.member);
      expect(r.joinedAt, DateTime.utc(2026, 10, 2));
      expect(r.expiresAt, DateTime.utc(2026, 10, 8));
      expect(r.studioAvatarUrl, isNull);
      expect(r.memberAvatarUrl, 'https://img.example/an.jpg');
      expect(r.studioName, 'Cúc Studio');
    });

    test('a malformed time, status or missing party is malformed', () {
      expect(() => studioRelationFromJson({...relation(), 'expiresAt': 'x'}),
          throwsA(isA<ApiException>()));
      expect(() => studioRelationFromJson({...relation(), 'status': 'odd'}),
          throwsA(isA<ApiException>()));
      expect(() => studioRelationFromJson({...relation()}..remove('memberId')),
          throwsA(isA<ApiException>()));
    });
  });

  group('Organizer', () {
    Map<String, Object?> organizer() => {
      'id': (_booking['organizer'] as Map)['id'],
      'name': (_booking['organizer'] as Map)['name'],
      'bio': 'Bãi đá ven sông',
      'avatarUrl': null,
      'status': 'active',
      'phoneVerified': true,
      'businessVerified': true,
      'payoutAccountOk': true,
      'canSell': true,
      'managedSpotIds': [(_booking['organizer'] as Map)['spot']['id']],
      'createdAt': '2026-10-01T00:00:00.000Z',
      'updatedAt': '2026-10-03T00:00:00.000Z',
    };

    test('the private organizer decodes, canSell stays derived', () {
      _golden(organizer(), 'Organizer');
      final o = organizerFromJson(organizer());
      expect(o.id, 'ctr_organizer');
      expect(o.phoneVerified, isTrue);
      expect(o.canSell, isTrue);
      expect(o.managedSpotIds, ['ctr_spot_bai_da']);
      expect(o.updatedAt, DateTime.utc(2026, 10, 3));
      final suspended = organizerFromJson({...organizer(), 'status': 'suspended'});
      expect(suspended.isActive, isFalse);
      expect(suspended.canSell, isFalse);
    });

    test('a malformed time or status is malformed', () {
      expect(() => organizerFromJson({...organizer(), 'createdAt': 'x'}),
          throwsA(isA<ApiException>()));
      expect(() => organizerFromJson({...organizer(), 'status': 'odd'}),
          throwsA(isA<ApiException>()));
      expect(() => organizerFromJson({...organizer()}..remove('phoneVerified')),
          throwsA(isA<ApiException>()));
    });
  });

  test('lib/data/{booking,addons,studio,organizer} import cloud_firestore '
      'only in firestore_* files', () {
    final offenders = <String>[];
    for (final dir in const ['booking', 'addons', 'studio', 'organizer']) {
      for (final f in Directory('lib/data/$dir').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        if (f.uri.pathSegments.last.startsWith('firestore_')) continue;
        if (f.readAsStringSync().contains('cloud_firestore')) {
          offenders.add(f.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
