import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_payout.dart';
import 'package:photobooking/data/staff/staff_payout_repository.dart';

import '../../support/staff_money_fixtures.dart';
import '../http/mock_api.dart';

const _hold = 'POST /v1/staff/payouts/p1/hold';

void main() {
  test('reads one tab, then the page after the cursor', () async {
    final api = MockApi({
      'GET /v1/staff/payouts': (_) => (
        200,
        pageJson([
          payoutRowJson('p1', chips: ['first_payout', 'name_review', 'new']),
        ], next: 'c2'),
      ),
    });
    final repo = HttpStaffPayoutRepository(api.api());
    for (final tab in StaffPayoutTab.values) {
      await repo.list(tab);
    }
    final page = await repo.list(StaffPayoutTab.onHold, after: 'c1');
    expect(api.requests.map((r) => r.url.queryParameters), [
      {'tab': 'needs_approval'},
      {'tab': 'on_hold'},
      {'tab': 'failed'},
      {'tab': 'on_hold', 'after': 'c1'},
    ]);
    expect(page.next, 'c2');
    final payout = page.items.single;
    expect(payout.payeeName, 'Minh Trí');
    expect(payout.amount, 2250000);
    expect(payout.accountLast4, '6789');
    expect(payout.createdAt, DateTime.utc(2026, 12, 27, 4, 5));
    expect(payout.flags, [
      StaffPayoutFlag.firstPayout,
      StaffPayoutFlag.nameReview,
    ], reason: 'a label this app does not know is left out');
  });

  test('money is whole đồng', () async {
    final api = MockApi({
      'GET /v1/staff/payouts': (_) => (
        200,
        pageJson([
          {...payoutRowJson('p1'), 'amountNet': 1.5},
        ]),
      ),
    });
    await expectLater(
      HttpStaffPayoutRepository(api.api()).list(StaffPayoutTab.failed),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          ApiException.malformed,
        ),
      ),
    );
  });

  test('counts', () async {
    final api = MockApi({
      'GET /v1/staff/payouts/counts': (_) => (
        200,
        {'needsApproval': 2, 'onHold': 1, 'failed': 4, 'processing': 9},
      ),
    });
    final counts = await HttpStaffPayoutRepository(api.api()).counts();
    expect(StaffPayoutTab.values.map(counts.of), [2, 1, 4]);
  });

  test('the detail; only a payout that has not left can be held', () async {
    final api = MockApi();
    final repo = HttpStaffPayoutRepository(api.api());
    for (final (status, canHold) in [
      ('pending', true),
      ('needs_approval', true),
      ('on_hold', false),
      ('processing', false),
      ('paid', false),
      ('failed', false),
      ('something_new', null),
    ]) {
      api.routes['GET /v1/staff/payouts/p1'] = (_) =>
          (200, payoutDetailJson('p1', status: status));
      final detail = await repo.payout('p1');
      expect(detail.status?.canHold, canHold, reason: status);
      expect(detail.items.map((i) => i.net), [1800000, 450000]);
      expect((detail.total, detail.fee, detail.tax), (2500000, 0, 250000));
    }
  });

  test('hold sends the reason under the given key', () async {
    final api = MockApi({
      _hold: (_) => (200, {'status': 'done'}),
    });
    final repo = HttpStaffPayoutRepository(api.api());
    for (var i = 0; i < 2; i++) {
      await repo.hold('p1', reason: 'Nghi gian lận', idempotencyKey: 'k1');
    }
    expect(api.calls, [_hold, _hold]);
    for (final r in api.requests) {
      expect(jsonDecode(r.body), {'reason': 'Nghi gian lận'});
      expect(r.headers['idempotency-key'], 'k1');
    }
  });

  test('names from papers and bank accounts, and business numbers, are not '
      'read anywhere in the staff code', () {
    final names = RegExp(
      r"legalName|holderName|taxCode|dateOfBirth|idNumber|bject\('business'\)",
    );
    for (final dir in ['lib/data/staff', 'lib/features/staff']) {
      for (final f in Directory(dir).listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        expect(names.stringMatch(f.readAsStringSync()), isNull, reason: f.path);
      }
    }
  });
}
