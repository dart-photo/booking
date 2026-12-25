// test/data/account/http_account_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/account/http_account_repository.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/wire.dart';

import '../contracts/account_repository_contract.dart';
import '../http/mock_api.dart';

void main() {
  setUp(() {
    RealtimeChannelHolder.current = FakeRealtimeChannel();
  });

  tearDown(() {
    RealtimeChannelHolder.current = null;
  });
  group('HttpAccountRepository', () {
    test('deletionBlockers maps items from GET /v1/me/account/blockers', () async {
      final api = MockApi({
        'GET ${ApiPaths.deletionBlockers}': (r) => (
              200,
              {
                'blockers': [
                  {
                    'kind': 'open_booking',
                    'count': 2,
                    'amount': null,
                    'first': {
                      'id': 'b1',
                      'title': 'Booking 1',
                      'day': '2026-10-25',
                    },
                  },
                  {
                    'kind': 'held_payment',
                    'count': 1,
                    'amount': 500000,
                  },
                ],
              },
            ),
      });

      final repo = HttpAccountRepository(api: api.api());
      final blockers = await repo.deletionBlockers();

      expect(blockers.length, 2);
      expect(blockers[0].kind, BlockerKind.openBooking);
      expect(blockers[0].count, 2);
      expect(blockers[0].first?.id, 'b1');
      expect(blockers[1].kind, BlockerKind.heldPayment);
      expect(blockers[1].amount, 500000);
      expect(api.calls, ['GET ${ApiPaths.deletionBlockers}']);
    });

    test('requestDeletion sends idempotency key and returns DateTime', () async {
      final now = DateTime.utc(2026, 11, 20, 10);
      final api = MockApi({
        'POST ${ApiPaths.accountDeletion}': (r) {
          expect(r.headers['idempotency-key'], isNotNull);
          return (200, {'status': 'deletion_pending', 'restoreUntil': now.toIso8601String()});
        },
      });

      final repo = HttpAccountRepository(api: api.api());
      final res = await repo.requestDeletion();
      expect(res, now);
      expect(api.calls, ['POST ${ApiPaths.accountDeletion}']);
    });

    test('requestDeletion maps 409 conflict to AccountException', () async {
      final api = MockApi({
        'POST ${ApiPaths.accountDeletion}': (r) => (409, apiError('conflict')),
      });

      final repo = HttpAccountRepository(api: api.api());
      await expectLater(
        repo.requestDeletion(),
        throwsA(isA<AccountException>().having((e) => e.code, 'code', 'conflict')),
      );
    });

    test('restore sends POST and maps errors', () async {
      final api = MockApi({
        'POST ${ApiPaths.accountRestore}': (r) => (200, {'status': 'active'}),
      });

      final repo = HttpAccountRepository(api: api.api());
      await repo.restore();
      expect(api.calls, ['POST ${ApiPaths.accountRestore}']);

      api.routes['POST ${ApiPaths.accountRestore}'] = (r) => (400, apiError('deadline_passed'));
      await expectLater(
        repo.restore(),
        throwsA(isA<AccountException>().having((e) => e.code, 'code', 'deadline_passed')),
      );
    });

    test('watchLock emits AccountLock or null based on status', () async {
      final now = DateTime.utc(2026, 11, 20, 10);
      final api = MockApi({
        'GET ${ApiPaths.account}': (r) => (200, {
              'status': 'deletion_pending',
              'restoreUntil': now.toIso8601String(),
            }),
      });

      final repo = HttpAccountRepository(api: api.api());
      final lock = await repo.watchLock('u1').first;
      expect(lock, isNotNull);
      expect(lock!.restoreUntil, now);

      api.routes['GET ${ApiPaths.account}'] = (r) => (200, {'status': 'active', 'restoreUntil': null});
      final activeLock = await repo.watchLock('u1').first;
      expect(activeLock, isNull);
    });

    test('requestExport sends idempotency key and returns DataExport', () async {
      final now = DateTime.utc(2026, 11, 20, 10);
      final expires = now.add(const Duration(days: 7));
      final api = MockApi({
        'POST ${ApiPaths.dataExports}': (r) {
          expect(r.headers['idempotency-key'], isNotNull);
          return (
            202,
            {
              'id': 'exp_1',
              'path': 'exports/u1/exp_1.json',
              'sizeBytes': 2048,
              'createdAt': now.toIso8601String(),
              'expiresAt': expires.toIso8601String(),
            },
          );
        },
      });

      final repo = HttpAccountRepository(api: api.api());
      final exp = await repo.requestExport();
      expect(exp.path, 'exports/u1/exp_1.json');
      expect(exp.sizeBytes, 2048);

      api.routes['POST ${ApiPaths.dataExports}'] = (r) => (429, apiError('limit_exceeded'));
      await expectLater(
        repo.requestExport(),
        throwsA(isA<AccountException>().having((e) => e.code, 'code', 'limit_exceeded')),
      );
    });

    test('watchExport parses DataExport and handles 404', () async {
      final now = DateTime.utc(2026, 11, 20, 10);
      final expires = now.add(const Duration(days: 7));
      final api = MockApi({
        'GET ${ApiPaths.latestDataExport}': (r) => (
              200,
              {
                'id': 'exp_1',
                'path': 'exports/u1/exp_1.json',
                'sizeBytes': 2048,
                'createdAt': now.toIso8601String(),
                'expiresAt': expires.toIso8601String(),
              },
            ),
      });

      final repo = HttpAccountRepository(api: api.api());
      final exp = await repo.watchExport('u1').first;
      expect(exp, isNotNull);
      expect(exp!.path, 'exports/u1/exp_1.json');

      api.routes['GET ${ApiPaths.latestDataExport}'] = (r) => (404, apiError('not_found'));
      final notFoundExp = await repo.watchExport('u1').first;
      expect(notFoundExp, isNull);
    });

    test('exportDownloadUrl parses download url from exportId', () async {
      final api = MockApi({
        'GET ${ApiPaths.dataExportDownload('exp_1')}': (r) =>
            (200, {'url': 'https://download.test/exp_1.json'}),
      });

      final repo = HttpAccountRepository(api: api.api());
      final uri = await repo.exportDownloadUrl('exports/u1/exp_1.json');
      expect(uri, Uri.parse('https://download.test/exp_1.json'));
    });

    test('setHiddenFromDiscovery sends PUT with hidden body', () async {
      final api = MockApi({
        'PUT ${ApiPaths.discoveryVisibility}': (r) {
          expect(jsonDecode(r.body), {'hidden': true});
          return (204, null);
        },
      });

      final repo = HttpAccountRepository(api: api.api());
      await repo.setHiddenFromDiscovery('u1', true);
      expect(api.calls, ['PUT ${ApiPaths.discoveryVisibility}']);
    });
  });

  accountRepositoryContract('HttpAccountRepository', ({
    bool deadlinePassedOnRestore = false,
    bool limitExceededOnExport = false,
    List<DeletionBlocker>? blockers,
  }) async {
    final now = DateTime.utc(2026, 11, 20, 10);
    var status = 'active';
    final api = MockApi({
      'GET ${ApiPaths.deletionBlockers}': (r) => (
            200,
            {
              'blockers': [
                for (final b in blockers ?? <DeletionBlocker>[])
                  {
                    'kind': switch (b.kind) {
                      BlockerKind.openBooking => 'open_booking',
                      BlockerKind.heldPayment => 'held_payment',
                      _ => 'open_booking',
                    },
                    'count': b.count,
                    'amount': b.amount,
                  },
              ],
            },
          ),
      'POST ${ApiPaths.accountDeletion}': (r) {
        status = 'deletion_pending';
        return (200, {'status': 'deletion_pending', 'restoreUntil': now.toIso8601String()});
      },
      'POST ${ApiPaths.accountRestore}': (r) {
        if (deadlinePassedOnRestore) return (400, apiError('deadline_passed'));
        status = 'active';
        return (200, {'status': 'active'});
      },
      'GET ${ApiPaths.account}': (r) => (
            200,
            {
              'status': status,
              'restoreUntil': status == 'deletion_pending' ? now.toIso8601String() : null,
            },
          ),
      'POST ${ApiPaths.dataExports}': (r) {
        if (limitExceededOnExport) return (429, apiError('limit_exceeded'));
        return (
          202,
          {
            'id': 'exp_1',
            'path': 'exports/u1/exp_1.json',
            'sizeBytes': 1024,
            'createdAt': now.toIso8601String(),
            'expiresAt': now.add(const Duration(days: 7)).toIso8601String(),
          },
        );
      },
      'GET ${ApiPaths.dataExportDownload('exp_1')}': (r) =>
          (200, {'url': 'https://download.test/exp_1.json'}),
      'PUT ${ApiPaths.discoveryVisibility}': (r) => (204, null),
    });

    final repo = HttpAccountRepository(api: api.api());
    return (repo: repo, uid: 'u1');
  });
}
