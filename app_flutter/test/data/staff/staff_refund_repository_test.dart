import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/data/staff/staff_refund.dart';
import 'package:photobooking/data/staff/staff_refund_repository.dart';

import '../../support/staff_money_fixtures.dart';
import '../http/mock_api.dart';

const _list = 'GET /v1/staff/refunds';

void main() {
  test('money held for long and refunds by hand are not in the app', () {
    expect(StaffRefundList.values.map((l) => l.code), [
      'failed',
      'stale',
      'awaiting_account',
    ]);
  });

  test('a row takes its state from its list', () async {
    final api = MockApi({
      _list: (_) => (200, pageJson([refundRowJson('r1')], next: 'c2')),
    });
    final repo = HttpStaffRefundRepository(api.api());
    for (final (list, status) in [
      (StaffRefundList.failed, StaffRefundStatus.failed),
      (StaffRefundList.stale, StaffRefundStatus.pending),
      (StaffRefundList.awaitingAccount, StaffRefundStatus.awaitingAccount),
    ]) {
      final page = await repo.list(list, after: 'c1');
      expect(page.items.single.status, status);
      expect(page.next, 'c2');
      expect(api.requests.last.url.queryParameters, {
        'tab': list.code,
        'after': 'c1',
      });
    }
  });

  test('"Chờ lâu" counts both lists', () async {
    final api = MockApi({
      'GET /v1/staff/refunds/counts': (_) => (
        200,
        {'failed': 1, 'stale': 2, 'awaitingAccount': 3, 'longHold': 90},
      ),
    });
    final counts = await HttpStaffRefundRepository(api.api()).counts();
    expect(counts.of(StaffRefundTab.failed), 1);
    expect(counts.of(StaffRefundTab.waiting), 5);
  });

  test('the detail, with and without a destination', () async {
    final api = MockApi({
      'GET /v1/staff/refunds/r1': (_) => (200, refundDetailJson('r1')),
      'GET /v1/staff/refunds/r2': (_) => (
        200,
        refundDetailJson('r2', status: 'awaiting_account', destination: false),
      ),
    });
    final repo = HttpStaffRefundRepository(api.api());
    final sent = await repo.refund('r1');
    expect(sent.refund.status, StaffRefundStatus.failed);
    expect((sent.bankName, sent.accountLast4), ('Vietcombank', '4321'));
    expect(sent.attempts, 3);
    expect(sent.lastAttemptAt, DateTime.utc(2026, 12, 27, 5));
    final waiting = await repo.refund('r2');
    expect(waiting.refund.status, StaffRefundStatus.awaitingAccount);
    expect((waiting.bankName, waiting.accountLast4), (null, null));
  });

  test('"Chờ lâu" joins the two lists by when the refund was made', () async {
    final api = MockApi({
      _list: (r) => (
        200,
        switch (r.url.queryParameters) {
          {'tab': 'stale', 'after': 's2'} => pageJson([
            refundRowJson('s-b', createdAt: '2026-12-26T00:00:00.000Z'),
          ]),
          {'tab': 'stale'} => pageJson([
            refundRowJson('s-a', createdAt: '2026-12-24T00:00:00.000Z'),
          ], next: 's2'),
          _ => pageJson([
            refundRowJson('w-a', createdAt: '2026-12-23T00:00:00.000Z'),
            refundRowJson('w-b', createdAt: '2026-12-25T00:00:00.000Z'),
          ]),
        },
      ),
    });
    final container = ProviderContainer(
      overrides: [apiClientProvider.overrideWithValue(api.api())],
    );
    addTearDown(container.dispose);
    final feed = staffRefundFeedProvider((
      uid: 'u1',
      tab: StaffRefundTab.waiting,
    ));
    container.listen(feed, (_, _) {});
    List<String> ids() => [
      for (final r in container.read(feed).value!.items) r.id,
    ];
    await container.read(feed.future);
    expect(ids(), ['w-a', 's-a', 'w-b']);
    expect(api.calls, hasLength(2));
    await container.read(feed.notifier).loadMore();
    expect(ids(), ['w-a', 's-a', 'w-b', 's-b']);
    expect(api.calls, hasLength(3), reason: 'only the list that goes on');
  });
}
