import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/instant/instant_models.dart';
import 'package:photobooking/data/instant/instant_wire.dart';

import '../events/openapi_schema_check.dart';

const _t = '2026-12-01T02:00:00.000Z';

DateTime _d(int minutes) =>
    DateTime.utc(2026, 12, 1, 2).add(Duration(minutes: minutes));
String _s(int minutes) => _d(minutes).toIso8601String();

/// A customer's full request as the server sends it (every required key).
Map<String, Object?> _wireRequest() => {
  'id': 'req1',
  'customerId': 'cus1',
  'customerName': 'Lan',
  'customerAvatarUrl': 'https://cdn.test/a.jpg',
  'status': 'assigned',
  'packageCode': 'p60',
  'durationMin': 60,
  'photos': 30,
  'genre': 'couple',
  'note': 'Áo dài',
  'meetPoint': {'lat': 10.7746, 'lng': 106.6924, 'name': 'Tao Đàn'},
  'areaLabel': 'Quận 1, TP.HCM',
  'amountVnd': 690000,
  'discountVnd': 0,
  'earningVnd': 690000,
  'platformFeeBp': 0,
  'arrivedCancelPhotographerPercent': 50,
  'payMethod': 'momo',
  'paid': true,
  'committed': true,
  'round': 2,
  'invitedTotal': 4,
  'roundsWithInvites': 2,
  'candidates': [
    {
      'photographerId': 'ph1',
      'name': 'An',
      'avatarUrl': null,
      'verified': true,
      'tomatoPct': 96,
      'reviewCount': 12,
      'completedCount': 30,
      'distanceKm': 1.5,
      'etaMinutes': 6,
      'photos': ['https://cdn.test/1.jpg'],
      'reasons': [
        {'code': 'genre', 'text': 'Chuyên chụp cặp đôi'},
        {'code': 'distance', 'text': 'Gần bạn'},
      ],
    },
  ],
  'offers': [
    {
      'photographerId': 'ph1',
      'name': 'An',
      'avatarUrl': null,
      'tomatoPct': 96,
      'reviewCount': 12,
      'etaMinutes': 6,
      'outcome': 'accepted',
      'expiresAt': _s(1),
    },
    {
      'photographerId': 'ph2',
      'name': 'Bình',
      'avatarUrl': 'https://cdn.test/b.jpg',
      'tomatoPct': 80,
      'reviewCount': 3,
      'etaMinutes': 9,
      'outcome': 'unavailable',
      'expiresAt': null,
    },
  ],
  'pendingInviteIds': ['ph3'],
  'roundEnded': false,
  'photographerId': 'ph1',
  'photographer': {
    'id': 'ph1',
    'name': 'An',
    'avatarUrl': null,
    'verified': true,
    'tomatoPct': 96,
    'reviewCount': 12,
    'completedCount': 30,
  },
  'chatId': 'chat1',
  'etaMinutes': 6,
  'assignedAt': _s(2),
  'freeCancelUntil': _s(7),
  'lateDeadlineAt': _s(20),
  'startedRouteAt': _s(3),
  'arrivedAt': _s(4),
  'startedAt': _s(5),
  'shootEndsAt': _s(65),
  'finishedAt': _s(66),
  'completedAt': _s(67),
  'cancelledAt': _s(8),
  'cancelledBy': 'photographer',
  'cancelRule': 'photographer_cancel',
  'refundPercent': 100,
  'feeVnd': 0,
  'searchDeadlineAt': _s(1),
  'paymentDeadlineAt': _s(9),
};

void main() {
  final contract = OpenApiSchemaCheck();

  test('the wire request sample conforms to the contract', () {
    expect(contract.validate('InstantRequest', _wireRequest()), isEmpty);
  });

  test('a request maps every field', () {
    final wire = instantRequestFromJson(_wireRequest());
    expect(wire, isNotNull);
    expect(wire!.status, InstantStatus.assigned);
    expect(wire.payMethod, PayMethod.momo);
    expect(wire.paid, isTrue);
    expect(wire.candidates.single.reasons, ['Chuyên chụp cặp đôi', 'Gần bạn']);
    expect(wire.offers.last.outcome, OfferOutcome.unavailable);
    expect(wire.cancelRule, InstantCancelRule.photographerCancel);
    expect(wire.paymentDeadlineAt, _d(9));
  });

  test('a photographer copy has null payMethod and paymentDeadlineAt', () {
    final json = {
      ..._wireRequest(),
      'payMethod': null,
      'paymentDeadlineAt': null,
      'candidates': const [],
      'offers': const [],
      'pendingInviteIds': const [],
    };
    expect(contract.validate('InstantRequest', json), isEmpty);
    final r = instantRequestFromJson(json)!;
    expect(r.payMethod, isNull);
    expect(r.paymentDeadlineAt, isNull);
    expect(r.candidates, isEmpty);
  });

  test("the discount is the customer's: absent on a photographer's copy, "
      'it reads 0 (be#207)', () {
    final customer = {..._wireRequest(), 'discountVnd': 69000};
    expect(contract.validate('InstantRequest', customer), isEmpty);
    final r = instantRequestFromJson(customer)!;
    expect(r.discountVnd, 69000);
    expect(r.amountVnd, 690000);
    expect(r.paidVnd, 621000);

    final photographer = _wireRequest()..remove('discountVnd');
    expect(contract.validate('InstantRequest', photographer), isEmpty);
    final job = instantRequestFromJson(photographer)!;
    expect(job.discountVnd, 0);
    expect(job.earningVnd, 690000);
  });

  test('an unknown status or genre reads as absent', () {
    expect(
      instantRequestFromJson({..._wireRequest(), 'status': 'from_the_future'}),
      isNull,
    );
    expect(
      instantRequestFromJson({..._wireRequest(), 'genre': 'wedding'}),
      isNull,
    );
  });

  test('an offer maps; an unknown outcome expires', () {
    final wire = {
      'id': 'o1',
      'requestId': 'req1',
      'round': 2,
      'offeredAt': _t,
      'expiresAt': _s(1),
      'outcome': 'pending',
      'packageCode': 'p60',
      'durationMin': 60,
      'photos': 30,
      'genre': 'portrait',
      'areaLabel': 'Quận 1',
      'distanceKm': 2.1,
      'etaMinutes': 8,
      'earningVnd': 552000,
      'note': 'Ghi chú',
      'invitedCount': 3,
    };
    expect(contract.validate('InstantOffer', wire), isEmpty);
    final offer = instantOfferFromJson(wire)!;
    expect(offer.id, 'o1');
    expect(offer.round, 2);
    expect(offer.offeredAt, DateTime.parse(_t));
    expect(offer.expiresAt, _d(1));
    expect(offer.outcome, OfferOutcome.pending);
    expect(
      instantOfferFromJson({...wire, 'outcome': 'weird'})!.outcome,
      OfferOutcome.expired,
    );
    expect(instantOfferFromJson({...wire, 'genre': 'wedding'}), isNull);
  });

  test('the presence maps and is strict', () {
    final row = {
      'online': true,
      'helpReady': true,
      'borderOnly': true,
      'currentSpot': {'id': 's1', 'name': 'Hồ Tây'},
      'priceListVersion': 1,
      'cityId': 'hcm',
      'lat': 10.7,
      'lng': 106.7,
      'accuracyM': 20,
      'heartbeatAt': _t,
      'activeRequestId': 'req1',
      'pendingOffers': [
        {'offerId': 'o1', 'requestId': 'req1', 'expiresAt': _s(1)},
      ],
      'profile': {
        'name': 'An',
        'avatarUrl': null,
        'verified': true,
        'providerType': 'freelancer',
        'tomatoPct': 90,
        'score': 4.5,
        'reviewCount': 3,
        'completedCount': 2,
        'specialties': ['portrait'],
        'photos': <String>[],
      },
      'reliability': {
        'offers': 1,
        'accepted': 1,
        'declined': 0,
        'expired': 0,
        'cancelled': 0,
        'late': 0,
        'noShow': 0,
      },
      'updatedAt': _t,
    };
    expect(contract.validate('InstantPresenceState', {'presence': row}), isEmpty);
    final state = liveShutterStateFromJson({'presence': row})!;
    expect(state.online, isTrue);
    expect(state.helpReady, isTrue);
    expect(state.borderOnly, isTrue);
    expect(state.currentSpot, (id: 's1', name: 'Hồ Tây'));
    final outside = {...row, 'currentSpot': null};
    expect(
      contract.validate('InstantPresenceState', {'presence': outside}),
      isEmpty,
    );
    expect(
      liveShutterStateFromJson({'presence': outside})!.currentSpot,
      isNull,
    );
    expect(state.priceListVersion, 1);
    expect(state.activeRequestId, 'req1');
    expect(liveShutterStateFromJson({'presence': null}), isNull);
    // Strict to the contract: no bare row, no bare null.
    for (final bad in <Object?>[row, null, 'x', {'presence': 3}]) {
      expect(
        () => liveShutterStateFromJson(bad),
        throwsA(isA<ApiException>()),
        reason: '$bad',
      );
    }
  });

  test('a track maps (heading is not kept)', () {
    final wire = {
      'lat': 10.78,
      'lng': 106.7,
      'accuracyM': 12.5,
      'heading': null,
      'at': _t,
    };
    expect(contract.validate('InstantTrack', wire), isEmpty);
    final track = instantTrackFromJson(wire)!;
    expect(track.lat, 10.78);
    expect(track.accuracyM, 12.5);
    expect(track.at, DateTime.parse(_t));
  });

  test('the config maps', () {
    final wire = {
      'enabled': true,
      'priceListVersion': 1,
      'platformFeeBp': 0,
      'instantArrivedCancelPhotographerPercent': 50,
      'packages': [
        {'code': 'p30', 'durationMin': 30, 'photos': 15, 'priceVnd': 390000},
        {'code': 'p60', 'durationMin': 60, 'photos': 30, 'priceVnd': 690000},
      ],
      'cityNames': ['TP.HCM', 'Hà Nội'],
    };
    expect(contract.validate('InstantConfig', wire), isEmpty);
    final config = instantConfigFromJson(wire);
    expect(config.enabled, isTrue);
    expect(config.priceListVersion, 1);
    expect(config.packages.map((p) => p.code), ['p30', 'p60']);
    expect(config.cityNames, ['TP.HCM', 'Hà Nội']);
  });

  test('the contact maps', () {
    final wire = {
      'name': 'Lan',
      'phone': '+84903123456',
      'allowZalo': true,
      'allowWhatsApp': false,
    };
    expect(contract.validate('InstantContact', wire), isEmpty);
    final contact = bookingContactFromInstantJson(wire);
    expect(contact.name, 'Lan');
    expect(contact.phone, '+84903123456');
    expect(contact.allowZalo, isTrue);
    expect(contact.allowWhatsApp, isFalse);
  });

  test('a payment result carries its discount, also for S04.04', () {
    Map<String, Object?> wire({int? discountVnd, required int amount}) => {
      'kind': 'payment',
      'amountVnd': 690000,
      'discountVnd': ?discountVnd,
      'instructions': {
        'paymentId': 'pay1',
        'subjectType': 'instant_request',
        'subjectId': 'req1',
        'method': 'bank_qr',
        'amount': amount,
        'expiresAt': _s(15),
        'transferCode': 'PB 7K2M9Q',
      },
    };
    final discounted = wire(discountVnd: 69000, amount: 621000);
    expect(contract.validate('InstantInviteResult', discounted), isEmpty);
    final r = instantInviteResultFromWire(discounted) as InstantPaymentNeeded;
    expect(r.amountVnd, 690000);
    expect(r.discountVnd, 69000);
    expect(r.instructions.amount, 621000);
    expect(r.instructions.discountVnd, 69000);

    for (final none in [0, null]) {
      final full = instantInviteResultFromWire(
        wire(discountVnd: none, amount: 690000),
      ) as InstantPaymentNeeded;
      expect(full.discountVnd, 0);
      expect(full.instructions.discountVnd, isNull);
    }
  });

  test('the cancel quote and the invite result map', () {
    final quote = {
      'rule': 'arrived',
      'refundPercent': 50,
      'refundVnd': 345000,
      'feeVnd': 345000,
      'amountVnd': 690000,
      'status': 'cancelled_by_customer',
    };
    expect(contract.validate('InstantCancelQuote', quote), isEmpty);
    final parsed = instantCancelQuoteFromWire(quote);
    expect(parsed.refundPercent, 50);
    expect(parsed.refundVnd, 345000);
    expect(
      instantInviteResultFromWire({
        'kind': 'invited',
        'invited': ['a'],
        'unavailable': ['b'],
      }),
      isA<InstantInvited>().having((r) => r.unavailable, 'unavailable', ['b']),
    );
    expect(
      instantInviteResultFromWire({'kind': 'price_changed', 'amountVnd': 5}),
      isA<InstantPriceChanged>(),
    );
    expect(
      () => instantInviteResultFromWire({'kind': 'x'}),
      throwsA(const InstantError('unknown')),
    );
  });
}
