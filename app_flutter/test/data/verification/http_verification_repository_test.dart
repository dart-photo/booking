// test/data/verification/http_verification_repository_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/verification/http_verification_repository.dart';
import 'package:photobooking/data/verification/verification.dart';
import 'package:photobooking/data/verification/verification_repository.dart';

import '../http/mock_api.dart';

void main() {
  group('HttpVerificationRepository (#53 A2)', () {
    test('watchRaw reads the record with ISO dates and the business document as docPath', () async {
      final mock = MockApi({
        'GET /v1/me/verification': (_) => (
          200,
          {
            'verification': {
              'uid': 'p1',
              'kind': 'studio',
              'status': 'submitted',
              'steps': {
                'phone': {'doneAt': '2026-10-10T08:00:00.000Z'},
                'fee': null,
                'identity': null,
                'rules': null,
              },
              'business': {
                'status': 'submitted',
                'docFileId': 'f1',
                'submittedAt': '2026-10-10T09:00:00.000Z',
              },
              'updatedAt': '2026-10-10T09:00:00.000Z',
            },
          },
        ),
      });
      final doc = await HttpVerificationRepository(
        mock.api(),
        channel: FakeRealtimeChannelStub(),
      ).watchRaw('p1').first;
      expect(doc?['status'], 'submitted');
      expect((doc?['business'] as Map)['docPath'], 'f1');
    });

    test('startFee returns PaymentInstructions; completeIdentity the masked name; submitBusiness sends docFileId', () async {
      final mock = MockApi({
        'POST /v1/me/verification/fee': (_) => (
          200,
          {
            'paymentId': 'fee1',
            'subjectType': 'verification_fee',
            'subjectId': 'p1',
            'method': 'bank_qr',
            'amount': 99000,
            'expiresAt': '2026-10-10T08:15:00.000Z',
            'transferCode': 'PB ABCDEF',
            'attempt': 1,
          },
        ),
        'POST /v1/me/verification/identity/complete': (_) =>
            (200, {'result': 'passed', 'maskedName': 'N*** A'}),
        'POST /v1/me/verification/business': (_) => (
          200,
          {
            'verification': {
              'business': {'status': 'submitted'},
            },
          },
        ),
      });
      final repo = HttpVerificationRepository(mock.api());
      expect((await repo.startFee(PayMethod.bankQr)).amount, 99000);
      expect(mock.requests.last.headers['idempotency-key'], isNotEmpty);
      expect(await repo.completeIdentity('s1'), 'N*** A');
      expect(
        await repo.submitBusiness(taxCode: '0312345678', docPath: 'f1'),
        BusinessStatus.submitted,
      );
      expect(mock.requests.last.body, contains('"docFileId":"f1"'));
    });

    test(
      'not_eligible on startIdentity maps to VerificationError(not_eligible)',
      () async {
        final mock = MockApi({
          'POST /v1/me/verification/identity': (_) =>
              (403, apiError('not_eligible')),
        });
        await expectLater(
          HttpVerificationRepository(mock.api())
              .startIdentity(IdentityMethod.vneid),
          throwsA(
            isA<VerificationError>().having(
              (e) => e.code,
              'code',
              'not_eligible',
            ),
          ),
        );
      },
    );
  });
}

class FakeRealtimeChannelStub extends FakeRealtimeChannel {}
