// test/data/partner/http_partner_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/partner/http_partner_repository.dart';
import 'package:photobooking/data/partner/partner_repository.dart';

import '../contracts/partner_contract.dart';
import '../http/mock_api.dart';

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  partnerRepositoryContract('Http', () async {
    final ch = FakeRealtimeChannel();
    final profiles = <String, Map<String, Object?>>{};
    final links = <String, Map<String, Object?>>{};
    var seq = 0;

    MockApi makeMock(String uid) => MockApi({
      'GET /v1/partners/me': (_) {
        final p = profiles[uid];
        if (p == null) return (404, apiError('not_found'));
        return (200, p);
      },
      'PUT /v1/partners/me': (r) {
        final body = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        final now = '2026-12-11T00:00:00Z';
        final p = <String, Object?>{
          'userId': uid,
          'kind': body['kind'],
          'headline': body['headline'],
          'verified': false,
          'suspended': false,
          'suspendedReason': null,
          'createdAt': now,
          'updatedAt': now,
        };
        profiles[uid] = p;
        return (200, {'providerType': 'partner', 'profile': p});
      },
      'GET /v1/partner-links': (_) => (
        200,
        {
          'items': [
            for (final l in links.values)
              if (l['photographerId'] == uid || l['partnerId'] == uid) l,
          ],
        },
      ),
      'POST /v1/partner-links': (r) {
        final body = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        final id = 'link_${++seq}';
        final now = '2026-12-11T00:00:00Z';
        final l = <String, Object?>{
          'id': id,
          'photographerId': uid,
          'partnerId': body['partnerId'],
          'status': 'invited',
          'invitedAt': now,
          'updatedAt': now,
        };
        links[id] = l;
        return (201, l);
      },
      'POST /v1/partner-links/link_1/respond': (r) => _respond('link_1', r, links),
      'POST /v1/partner-links/link_2/respond': (r) => _respond('link_2', r, links),
      'DELETE /v1/partner-links/link_1': (_) => _end('link_1', uid, links),
      'DELETE /v1/partner-links/link_2': (_) => _end('link_2', uid, links),
    });

    return PartnerHarness(
      as: (uid) => HttpPartnerRepository(makeMock(uid).api(), uid: uid, channel: ch),
      photographerId: 'photo_1',
      partnerId: 'partner_1',
      bookingWithPartnerLine: () async {
        final json = <String, Object?>{
          'id': 'b1',
          'customerId': 'cust_1',
          'photographerId': 'photo_1',
          'serviceId': 'svc_1',
          'serviceSnapshot': {
            'name': 'Gói ngoại cảnh',
            'price': 1500000,
            'durationMinutes': 120,
          },
          'day': '2026-12-20',
          'start': '09:00',
          'end': '11:00',
          'place': {'name': 'Hồ Tây'},
          'addons': [
            {
              'addonId': 'addon_1',
              'kind': 'makeup',
              'name': 'Trang điểm',
              'unit': 'per_person',
              'unitPrice': 500000,
              'qty': 1,
              'amount': 500000,
              'partnerId': 'partner_1',
              'partnerName': 'Mai Makeup',
            },
          ],
          'shares': [
            {
              'partyId': 'photo_1',
              'role': 'photographer',
              'amountVnd': 1500000,
              'status': 'active',
            },
            {
              'partyId': 'partner_1',
              'role': 'partner',
              'amountVnd': 500000,
              'status': 'active',
            },
          ],
          'status': 'upcoming',
          'deposit': 2000000,
          'remaining': 0,
          'version': 1,
          'createdAt': '2026-12-11T00:00:00Z',
          'updatedAt': '2026-12-11T00:00:00Z',
        };
        return bookingFromJson(json);
      },
    );
  });

  group('HttpPartnerRepository', () {
    test('listPhotographerPartners decodes items', () async {
      final mock = MockApi({
        'GET /v1/photographers/photo_1/partners': (_) => (
          200,
          {
            'items': [
              {
                'partnerId': 'p1',
                'name': 'Mai Makeup',
                'avatarUrl': null,
                'kind': 'makeup',
                'headline': 'Cô dâu',
                'verified': true,
                'tomatoPct': 98,
                'reviewCount': 12,
              },
            ],
          },
        ),
      });
      final repo = HttpPartnerRepository(mock.api(), uid: 'cust_1', channel: channel);
      final list = await repo.listPhotographerPartners('photo_1');
      expect(list, hasLength(1));
      expect(list.single.partnerId, 'p1');
      expect(list.single.kind, PartnerKind.makeup);
      expect(list.single.tomatoPct, 98);
    });

    test('watchEarnings decodes summary and items', () async {
      final mock = MockApi({
        'GET /v1/partners/me/earnings': (_) => (
          200,
          {
            'heldVnd': 500000,
            'releasedVnd': 1000000,
            'refundedVnd': 0,
            'items': [
              {
                'bookingId': 'b1',
                'day': '2026-12-20',
                'amountVnd': 500000,
                'grossVnd': 500000,
                'refundedVnd': 0,
                'releasedVnd': 0,
                'status': 'active',
              },
            ],
          },
        ),
      });
      final repo = HttpPartnerRepository(mock.api(), uid: 'p1', channel: channel);
      final summary = await repo.watchEarnings().first;
      expect(summary.heldVnd, 500000);
      expect(summary.releasedVnd, 1000000);
      expect(summary.items.single.bookingId, 'b1');
    });

    test('cancelPartnerLine posts and decodes refundAmount and shares', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/partner-lines/p1/cancel': (_) => (
          200,
          {
            'refundAmount': 500000,
            'shares': [
              {
                'partyId': 'photo_1',
                'role': 'photographer',
                'amountVnd': 1500000,
                'status': 'active',
              },
              {
                'partyId': 'p1',
                'role': 'partner',
                'amountVnd': 0,
                'status': 'cancelled',
              },
            ],
          },
        ),
      });
      final repo = HttpPartnerRepository(mock.api(), uid: 'cust_1', channel: channel);
      final res = await repo.cancelPartnerLine(bookingId: 'b1', partnerId: 'p1');
      expect(res.refundAmount, 500000);
      expect(res.shares, hasLength(2));
      expect(res.shares[1].status, 'cancelled');
    });

    test('addPartnerLine posts and decodes checkout', () async {
      final mock = MockApi({
        'POST /v1/bookings/b1/partner-lines': (r) {
          final body = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          expect(body, {'addonId': 'a1', 'qty': 2, 'method': 'bank_qr'});
          return (
            201,
            {
              'paymentId': 'pay_1',
              'amount': 500000,
              'checkout': {
                'paymentId': 'pay_1',
                'method': 'bank_qr',
                'amount': 500000,
                'expiresAt': '2026-12-11T01:00:00Z',
                'transferCode': 'PT123456',
                'attempt': 1,
              },
            },
          );
        },
      });
      final repo = HttpPartnerRepository(mock.api(), uid: 'cust_1', channel: channel);
      final res = await repo.addPartnerLine(
        bookingId: 'b1',
        addonId: 'a1',
        qty: 2,
        method: 'bank_qr',
      );
      expect(res.paymentId, 'pay_1');
      expect(res.amount, 500000);
      expect(res.checkout.transferCode, 'PT123456');
    });
  });
}

(int, Object?) _respond(
  String id,
  dynamic r,
  Map<String, Map<String, Object?>> links,
) {
  final l = links[id];
  if (l == null) return (404, apiError('not_found'));
  final body = jsonDecode(utf8.decode(r.bodyBytes as List<int>)) as Map<String, dynamic>;
  final accept = body['accept'] == true;
  final now = '2026-12-11T00:01:00Z';
  final updated = {
    ...l,
    'status': accept ? 'active' : 'declined',
    'respondedAt': now,
    'updatedAt': now,
  };
  links[id] = updated;
  return (200, updated);
}

(int, Object?) _end(
  String id,
  String uid,
  Map<String, Map<String, Object?>> links,
) {
  final l = links[id];
  if (l == null) return (404, apiError('not_found'));
  final now = '2026-12-11T00:02:00Z';
  links[id] = {
    ...l,
    'status': 'ended',
    'endedAt': now,
    'endedBy': uid,
    'updatedAt': now,
  };
  return (204, null);
}
