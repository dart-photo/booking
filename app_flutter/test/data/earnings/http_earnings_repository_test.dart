// test/data/earnings/http_earnings_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/earnings/earnings.dart';
import 'package:photobooking/data/earnings/http_earnings_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';

import '../http/mock_api.dart';

void main() {
  group('HttpEarningsRepository (#53 A2)', () {
    test('summary and items refetch on user:<uid>:earnings', () async {
      var held = 1000;
      final mock = MockApi({
        'GET /v1/me/earnings': (_) => (
          200,
          {
            'payeeId': 'p1',
            'heldAmount': held,
            'soonAmount': 0,
            'receivedAmount': 0,
            'lastPayout': {
              'id': 'po1',
              'status': 'failed',
              'at': '2026-10-10T08:00:00.000Z',
            },
            'updatedAt': '2026-10-10T08:00:00.000Z',
          },
        ),
        'GET /v1/me/earnings/items': (_) => (
          200,
          {
            'items': [
              {
                'id': 'e1',
                'payeeId': 'p1',
                'subjectType': 'booking',
                'subjectId': 'b1',
                'counterpartName': 'K',
                'subjectLabel': 'Gói',
                'day': '2026-10-15',
                'amount': 1000,
                'platformFee': 0,
                'taxWithheld': 70,
                'netAmount': 930,
                'feeRateBp': 0,
                'taxRateBp': 700,
                'estimated': true,
                'milestonesDone': null,
                'milestonesTotal': null,
                'state': 'held',
                'holdReason': null,
                'paidOutAt': null,
                'updatedAt': '2026-10-10T08:00:00.000Z',
              },
            ],
            'next': null,
          },
        ),
      });
      final channel = FakeRealtimeChannel();
      final repo = HttpEarningsRepository(mock.api(), channel: channel);
      final seen = <int>[];
      final sub = repo.watchSummary('p1').listen((s) => seen.add(s.heldVnd));
      await pumpEventQueue();
      held = 2000;
      channel.emit(
        const ChangeEvent(topic: 'user:p1:earnings', kind: 'changed'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 400));
      await pumpEventQueue();
      await sub.cancel();
      expect(seen.last, 2000);
      final items = await repo.watchItems('p1', limit: 10).first;
      expect([items.single.id, items.single.netVnd], ['e1', 930]);
    });

    test('saveAccount sends an Idempotency-Key and returns activeFrom; the account view reads the masked fields', () async {
      final mock = MockApi({
        'PUT /v1/me/payout-account': (_) => (
          200,
          {
            'accountId': 'acc1',
            'accountLast4': '1222',
            'activeFrom': '2026-10-13T08:00:00.000Z',
            'nameStatus': 'matched',
          },
        ),
        'GET /v1/me/payout-account': (_) => (
          200,
          {
            'account': {
              'accountId': 'acc1',
              'bankCode': 'VCB',
              'accountLast4': '1222',
              'holderName': 'NGUYEN VAN A',
              'nameStatus': 'matched',
              'activeFrom': '2026-10-13T08:00:00.000Z',
            },
          },
        ),
      });
      final repo = HttpEarningsRepository(
        mock.api(),
        channel: FakeRealtimeChannel(),
      );
      final saved = await repo.saveAccount(
        bankCode: 'VCB',
        accountNumber: '0071000111222',
        otpCode: '123456',
      );
      expect(saved.activeFrom, DateTime.utc(2026, 10, 13, 8));
      expect(mock.requests.single.headers['idempotency-key'], isNotEmpty);
      final view = await repo.watchAccount('p1').first;
      expect([view?.accountLast4, view?.holderName], ['1222', 'NGUYEN VAN A']);
    });

    for (final code in [
      'otp_required',
      'otp_invalid',
      'name_mismatch',
      'limit_exceeded',
    ]) {
      test('$code maps to PayoutAccountError($code)', () async {
        final mock = MockApi({
          'PUT /v1/me/payout-account': (_) => (409, apiError(code)),
        });
        await expectLater(
          HttpEarningsRepository(mock.api())
              .saveAccount(bankCode: 'VCB', accountNumber: '0071000111222'),
          throwsA(
            isA<PayoutAccountError>().having((e) => e.code, 'code', code),
          ),
        );
      });
    }
  });
}
