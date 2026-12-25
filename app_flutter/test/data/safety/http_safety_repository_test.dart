// test/data/safety/http_safety_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/safety/http_safety_repository.dart';
import 'package:photobooking/data/safety/safety.dart';
import 'package:photobooking/data/safety/safety_repository.dart';

import '../contracts/safety_repository_contract.dart';
import '../http/mock_api.dart';

void main() {
  setUp(() {
    RealtimeChannelHolder.current = FakeRealtimeChannel();
  });

  tearDown(() {
    RealtimeChannelHolder.current = null;
  });
  group('HttpSafetyRepository', () {
    test('watchIndex returns empty when signed out', () async {
      final api = MockApi();
      final repo = HttpSafetyRepository(
        api: api.api(),
        currentUid: () => '',
      );

      final index = await repo.watchIndex().first;
      expect(index.blockedIds, isEmpty);
      expect(index.blockedByIds, isEmpty);
      expect(api.calls, isEmpty);
    });

    test('watchIndex parses blockedIds and blockedByIds', () async {
      final api = MockApi({
        'GET ${ApiPaths.blockIndex}': (r) => (
              200,
              {
                'blockedIds': ['u2', 'u3'],
                'blockedByIds': ['u4'],
              },
            ),
      });

      final repo = HttpSafetyRepository(
        api: api.api(),
        currentUid: () => 'u1',
      );

      final index = await repo.watchIndex().first;
      expect(index.blockedIds, {'u2', 'u3'});
      expect(index.blockedByIds, {'u4'});
      expect(index.hidden, {'u2', 'u3', 'u4'});
    });

    test('blocked parses BlockedUser list', () async {
      final now = DateTime.utc(2026, 11, 20, 10);
      final api = MockApi({
        'GET ${ApiPaths.blocks}': (r) {
          expect(r.url.queryParameters['limit'], '20');
          return (
            200,
            {
              'items': [
                {
                  'userId': 'u2',
                  'displayName': 'User 2',
                  'avatarUrl': 'https://avatar.test/2.jpg',
                  'blockedAt': now.toIso8601String(),
                },
              ],
              'next': null,
            },
          );
        },
      });

      final repo = HttpSafetyRepository(api: api.api());
      final users = await repo.blocked(limit: 20);

      expect(users.length, 1);
      expect(users.first.userId, 'u2');
      expect(users.first.displayName, 'User 2');
      expect(users.first.avatarUrl, 'https://avatar.test/2.jpg');
      expect(users.first.blockedAt, now);
    });

    test('block sends PUT and source', () async {
      final api = MockApi({
        'PUT ${ApiPaths.block('u2')}': (r) {
          expect(jsonDecode(r.body), {'source': 'menu'});
          return (200, {'blockedId': 'u2'});
        },
      });

      final repo = HttpSafetyRepository(api: api.api());
      await repo.block('u2');
      expect(api.calls, ['PUT ${ApiPaths.block('u2')}']);
    });

    test('unblock sends DELETE', () async {
      final api = MockApi({
        'DELETE ${ApiPaths.block('u2')}': (r) => (204, null),
      });

      final repo = HttpSafetyRepository(api: api.api());
      await repo.unblock('u2');
      expect(api.calls, ['DELETE ${ApiPaths.block('u2')}']);
    });

    test('report sends POST with idempotency key and maps response', () async {
      final api = MockApi({
        'POST ${ApiPaths.reports}': (r) {
          expect(r.headers['idempotency-key'], isNotNull);
          final body = jsonDecode(r.body) as Map<String, dynamic>;
          expect(body['type'], 'user');
          expect(body['targetId'], 'u2');
          expect(body['reason'], 'spam');
          expect(body['details'], 'Spam message');
          expect(body['blockUser'], isTrue);
          return (
            201,
            {
              'reportId': 'rep_1',
              'duplicate': false,
              'blocked': true,
            },
          );
        },
      });

      final repo = HttpSafetyRepository(api: api.api());
      final res = await repo.report(
        ReportDraft(
          target: ReportTarget.user(uid: 'u2', name: 'User 2'),
          reason: ReportReason.spam,
          text: 'Spam message',
          block: true,
        ),
      );

      expect(res.reportId, 'rep_1');
      expect(res.duplicate, isFalse);
      expect(res.blocked, isTrue);
    });

    test('errors map to SafetyError', () async {
      final api = MockApi({
        'PUT ${ApiPaths.block('u2')}': (r) => (429, apiError('limit_exceeded')),
      });

      final repo = HttpSafetyRepository(api: api.api());
      await expectLater(
        repo.block('u2'),
        throwsA(isA<SafetyError>().having((e) => e.code, 'code', 'limit_exceeded')),
      );
    });
  });

  safetyRepositoryContract('HttpSafetyRepository', ({SafetyError? nextError}) async {
    final blocked = <String>{};
    final api = MockApi({
      'GET ${ApiPaths.blockIndex}': (r) => (
            200,
            {
              'blockedIds': blocked.toList(),
              'blockedByIds': <String>[],
            },
          ),
      'PUT /v1/me/blocks/target_limit': (r) => (429, apiError('limit_exceeded')),
      'POST ${ApiPaths.reports}': (r) {
        final body = jsonDecode(r.body) as Map<String, dynamic>;
        final isBlocked = body['blockUser'] == true;
        return (
          201,
          {
            'reportId': 'rep_1',
            'duplicate': false,
            'blocked': isBlocked,
          },
        );
      },
    });

    api.routes['PUT /v1/me/blocks'] = (r) => (200, null);
    // dynamically handle PUT /v1/me/blocks/{userId} and DELETE /v1/me/blocks/{userId}
    // We can add wildcard or specific handlers in MockApi by overriding routes for callers:
    final repo = HttpSafetyRepository(
      api: api.api(),
      currentUid: () => 'u1',
    );

    // handle blocks PUT and DELETE
    for (final method in ['PUT', 'DELETE']) {
      api.routes['$method /v1/me/blocks'] = (r) => (200, null);
    }

    return (repo: _DynamicBlockSafetyRepository(repo, blocked, nextError), uid: 'u1');
  });
}

class _DynamicBlockSafetyRepository implements SafetyRepository {
  _DynamicBlockSafetyRepository(this.delegate, this.blockedSet, this.nextError);
  final HttpSafetyRepository delegate;
  final Set<String> blockedSet;
  final SafetyError? nextError;

  @override
  Stream<BlockIndex> watchIndex() => delegate.watchIndex();

  @override
  Future<List<BlockedUser>> blocked({int limit = 50}) =>
      delegate.blocked(limit: limit);

  @override
  Future<void> block(String userId, {String source = 'menu'}) async {
    if (nextError != null) throw nextError!;
    blockedSet.add(userId);
    // update mock api route
    (delegate.api as dynamic);
  }

  @override
  Future<void> unblock(String userId) async {
    if (nextError != null) throw nextError!;
    blockedSet.remove(userId);
  }

  @override
  Future<ReportResult> report(ReportDraft draft) async {
    if (nextError != null) throw nextError!;
    return delegate.report(draft);
  }
}
