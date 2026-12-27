import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_report.dart';
import 'package:photobooking/data/staff/staff_report_repository.dart';

import '../../support/staff_reports.dart';
import '../http/mock_api.dart';

void main() {
  const key = 'message:c1~m1';
  // MockApi matches the path as sent, where the key is encoded.
  const path = '/v1/staff/reports/message%3Ac1~m1';
  late MockApi api;
  late HttpStaffReportRepository repo;

  setUp(() {
    api = MockApi();
    repo = HttpStaffReportRepository(api.api());
  });

  StaffReportDetail detailOf(String type, {bool owner = true}) =>
      StaffReportDetail.fromJson(
        reportDetailJson(
          reportRowJson('$type:x'),
          owner: owner ? reportOwnerJson() : null,
        ),
      );

  group('reportActionsOf', () {
    const all = {
      ReportAction.dismiss,
      ReportAction.takedown,
      ReportAction.takedownD7,
      ReportAction.takedownD30,
    };
    const noLock = {ReportAction.dismiss, ReportAction.takedown};
    for (final type in ['post', 'message', 'job', 'recruit_post']) {
      test(type, () {
        expect(reportActionsOf(detailOf(type)), all);
        expect(reportActionsOf(detailOf(type, owner: false)), noLock);
      });
    }
    test('spot', () => expect(reportActionsOf(detailOf('spot')), noLock));
    test('user', () {
      expect(reportActionsOf(detailOf('user')), {
        ReportAction.dismiss,
        ReportAction.takedownD7,
        ReportAction.takedownD30,
      });
    });
    test('event', () {
      expect(reportActionsOf(detailOf('event')), {ReportAction.dismiss});
    });
    test('a kind the app does not know', () {
      expect(reportActionsOf(detailOf('story')), isEmpty);
    });
    test('a lock is 7 or 30 days, nothing else', () {
      expect(ReportAction.values, all);
      expect(ReportAction.values.map((a) => a.lockDays), [null, null, 7, 30]);
    });
  });

  test('nextOpenReport: the one that followed and is still open, else the '
      'first, else none', () {
    StaffReportRow row(String id) =>
        StaffReportRow.fromJson(reportRowJson('post:$id'));
    final [a, b, c, d] = ['a', 'b', 'c', 'd'].map(row).toList();
    String? next(List<StaffReportRow> before, List<StaffReportRow> fresh) =>
        nextOpenReport(
          handled: 'post:b',
          before: before,
          fresh: fresh,
        )?.targetKey;
    expect(next([a, b, c, d], [a, c, d]), 'post:c');
    expect(next([a, b, c, d], [a, d]), 'post:d');
    expect(next([a, b], [a]), 'post:a');
    expect(next([], [b, d]), 'post:d');
    expect(next([a, b, c], [b]), isNull);
  });

  test(
    'list asks for the tab and the next page, in the server\'s order',
    () async {
      api.routes['GET /v1/staff/reports'] = (_) => (
        200,
        {
          'items': [
            reportRowJson('post:z', priority: true, overdue: true),
            reportRowJson('story:a', topReason: null, owner: null),
          ],
          'next': 'n1',
        },
      );
      final page = await repo.list(StaffReportTab.open);
      expect(page.items.map((r) => r.targetKey), ['post:z', 'story:a']);
      expect(page.items.last.type, ReportTargetType.unknown);
      expect(page.next, 'n1');
      await repo.list(StaffReportTab.handled, after: 'n1');
      expect(api.requests.map((r) => r.url.queryParameters), [
        {'tab': 'open'},
        {'tab': 'handled', 'after': 'n1'},
      ]);
    },
  );

  test('detail and context', () async {
    api.routes['GET $path'] = (_) => (
      200,
      reportDetailJson(
        reportRowJson(key, excerpt: 'Chuyển khoản trước nhé'),
        owner: reportOwnerJson(
          status: 'suspended',
          until: '2027-01-02T00:00:00.000Z',
        ),
        current: {
          'deleted': true,
          'name': null,
          'excerpt': null,
          'imageUrl': null,
        },
      ),
    );
    final detail = await repo.detail(key);
    expect(detail.group.type, ReportTargetType.message);
    expect(detail.current, isNull);
    expect(detail.owner!.locked, isTrue);
    expect(detail.owner!.lockedUntil, DateTime.utc(2027, 1, 2));
    expect(detail.reports.map((r) => r.newAccount), [true, false]);

    api.routes['GET $path/context'] = (_) => (
      200,
      {
        'targetKey': key,
        'chatId': 'c1',
        'messageId': 'm1',
        'items': [
          {
            'id': 'm1',
            'senderId': 'o1',
            'senderName': 'Quang Studio',
            'type': 'text',
            'body': 'a',
            'createdAt': '2026-12-26T05:00:00.000Z',
            'deleted': false,
            'reported': true,
          },
        ],
      },
    );
    expect((await repo.context(key)).single.reported, isTrue);
  });

  test('a missing field is malformed', () {
    api.routes['GET $path'] = (_) => (200, {'group': reportRowJson(key)});
    expect(
      repo.detail(key),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'malformed')),
    );
  });

  group('decide', () {
    Object? body(http.Request r) => jsonDecode(r.body);

    setUp(
      () =>
          api.routes['POST $path/decide'] = (_) =>
              (200, reportDecisionJson(key)),
    );

    test('without a lock there is no suspend', () async {
      for (final (action, code) in [
        (ReportAction.dismiss, 'dismiss'),
        (ReportAction.takedown, 'takedown'),
      ]) {
        final changed = await repo.decide(
          key,
          action,
          note: 'ghi chú',
          idempotencyKey: 'k1',
        );
        expect(changed, isTrue);
        expect(body(api.requests.last), {'action': code, 'note': 'ghi chú'});
      }
    });

    test('a lock sends its level and reason, and the key', () async {
      for (final (action, level) in [
        (ReportAction.takedownD7, 'd7'),
        (ReportAction.takedownD30, 'd30'),
      ]) {
        await repo.decide(
          key,
          action,
          reason: ViolationReason.stolenPhotos,
          note: 'ghi chú',
          idempotencyKey: 'k1',
        );
        expect(body(api.requests.last), {
          'action': 'takedown',
          'suspend': {'level': level, 'reason': 'stolen_photos'},
          'note': 'ghi chú',
        });
        expect(api.requests.last.headers['idempotency-key'], 'k1');
      }
    });

    test('a lock needs a reason, and only a lock has one', () {
      for (final (action, reason) in [
        (ReportAction.takedownD7, null),
        (ReportAction.dismiss, ViolationReason.scam),
      ]) {
        expect(
          repo.decide(
            key,
            action,
            reason: reason,
            note: 'ghi chú',
            idempotencyKey: 'k1',
          ),
          throwsArgumentError,
        );
      }
      expect(api.requests, isEmpty);
    });

    test('already decided: nothing changed', () async {
      api.routes['POST $path/decide'] = (_) =>
          (200, reportDecisionJson(key, already: true));
      expect(
        await repo.decide(
          key,
          ReportAction.takedown,
          note: 'ghi chú',
          idempotencyKey: 'k1',
        ),
        isFalse,
      );
    });
  });

  group('the list', () {
    late ProviderContainer container;
    final open = staffReportsProvider((uid: 'u1', tab: StaffReportTab.open));

    setUp(() {
      container = ProviderContainer(
        overrides: [staffReportRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      container.listen(open, (_, _) {});
    });

    test(
      'adds pages once each, and keeps what it has when one fails',
      () async {
        var failing = false;
        api.routes['GET /v1/staff/reports'] = (r) {
          if (failing) throw http.ClientException('down');
          return r.url.queryParameters['after'] == null
              ? (
                  200,
                  {
                    'items': [reportRowJson('post:a'), reportRowJson('post:b')],
                    'next': 'n1',
                  },
                )
              : (
                  200,
                  {
                    'items': [reportRowJson('post:b'), reportRowJson('post:c')],
                    'next': null,
                  },
                );
        };
        await container.read(open.future);
        final list = container.read(open.notifier);

        failing = true;
        await list.more();
        var state = container.read(open).requireValue;
        expect(state.items, hasLength(2));
        expect(state.moreError, isA<ApiException>());

        failing = false;
        await Future.wait([list.more(), list.more()]);
        state = container.read(open).requireValue;
        expect(state.items.map((r) => r.targetKey), [
          'post:a',
          'post:b',
          'post:c',
        ]);
        expect(state.moreError, isNull);
        expect(api.requests, hasLength(3));

        await list.more();
        expect(api.requests, hasLength(3), reason: 'no page left');
      },
    );
  });
}
