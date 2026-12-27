import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_support.dart';
import 'package:photobooking/data/staff/staff_support_repository.dart';
import 'package:photobooking/data/support/support_thread.dart';

import '../http/mock_api.dart';

const _root = '/v1/staff/support';

Map<String, Object?> _row(String id, {String? assigneeId}) => {
  'id': id,
  'kind': 'dispute',
  'status': 'open',
  'awaitingStaff': true,
  'overdue': true,
  'ownerName': 'Hà',
  'disputeId': '01DISPUTEK7Q2',
  'assigneeId': assigneeId,
  'preview': 'Chào',
  'lastSenderRole': 'customer',
  'lastMessageAt': '2026-12-26T17:05:00.000Z',
  'createdAt': '2026-12-20T00:00:00.000Z',
};

Map<String, Object?> _message(String id, String at) => {
  'id': id,
  'senderRole': 'staff',
  'senderName': 'Hỗ trợ',
  'body': 'body $id',
  'createdAt': at,
};

void main() {
  late MockApi api;
  late HttpStaffSupportRepository repo;

  setUp(() {
    api = MockApi();
    repo = HttpStaffSupportRepository(api.api());
  });

  Object? sent() => jsonDecode(api.requests.last.body);
  String? key() => api.requests.last.headers['idempotency-key'];

  test('counts', () async {
    api.routes['GET $_root/counts'] = (_) =>
        (200, {'awaiting': 3, 'overdue': 1, 'mine': 2});
    final counts = await repo.counts();
    expect((counts.awaiting, counts.overdue, counts.mine), (3, 1, 2));
  });

  test('a page of each filter, with after and help only', () async {
    api.routes['GET $_root/threads'] = (_) => (
      200,
      {
        'items': [_row('t1')],
        'next': 'c2',
      },
    );
    final page = await repo.threads(StaffInboxFilter.awaiting);
    expect(api.requests.last.url.queryParameters, {'filter': 'awaiting'});
    expect(page.next, 'c2');
    final thread = page.items.single;
    expect(thread.isDispute, isTrue);
    expect(thread.open, isTrue);
    expect(thread.lastSenderRole, SupportSenderRole.customer);
    expect(thread.lastMessageAt, DateTime.utc(2026, 12, 26, 17, 5));

    await repo.threads(StaffInboxFilter.mine, after: 'c2');
    expect(api.requests.last.url.queryParameters, {
      'filter': 'mine',
      'after': 'c2',
    });
    await repo.threads(StaffInboxFilter.closed, helpOnly: true);
    expect(api.requests.last.url.queryParameters, {
      'filter': 'closed',
      'kind': 'help',
    });
  });

  test('a thread, then only what came since', () async {
    var messages = [
      _message('m1', '2026-12-27T01:00:00.000Z'),
      _message('m2', '2026-12-27T02:00:00.123Z'),
    ];
    api.routes['GET $_root/threads/t1'] = (_) => (
      200,
      {
        ..._row('t1', assigneeId: 'u9'),
        'messages': messages,
        'assignee': {'id': 'u9', 'displayName': 'Minh'},
        'notes': [
          {
            'id': 'n1',
            'authorId': 'u9',
            'authorName': null,
            'body': 'note',
            'createdAt': '2026-12-27T01:30:00.000Z',
          },
        ],
      },
    );
    final first = await repo.thread('t1');
    expect(api.requests.last.url.queryParameters, isEmpty);
    expect(first.assigneeName, 'Minh');
    expect(first.notes.single.body, 'note');
    expect(first.cut, isFalse);

    messages = [
      _message('m2', '2026-12-27T02:00:00.123Z'),
      _message('m3', '2026-12-27T03:00:00.000Z'),
    ];
    final since = await repo.thread('t1', since: first.messages.last.createdAt);
    expect(api.requests.last.url.queryParameters, {
      'since': '2026-12-27T02:00:00.123Z',
    });
    final both = first.followedBy(since);
    expect([for (final m in both.messages) m.id], ['m1', 'm2', 'm3']);
    expect(both.notes, hasLength(1));
  });

  test('taking and releasing say who was expected, without a key', () async {
    api.routes['POST $_root/threads/t1/assign'] = (_) =>
        (200, {'assigneeId': null});
    await repo.assign('t1', assigneeId: 'me', expected: null);
    // Present and null: absent would let the last caller win.
    expect(sent(), {'assigneeId': 'me', 'expectedAssigneeId': null});
    expect(key(), isNull);
    await repo.assign('t1', assigneeId: null, expected: 'me');
    expect(sent(), {'assigneeId': null, 'expectedAssigneeId': 'me'});
  });

  test('a reply and a note carry the id of the caller as their key; nothing '
      'says who wrote them', () async {
    api.routes['POST $_root/threads/t1/reply'] = (_) =>
        (200, {'threadId': 't1', 'messageId': 'M1'});
    api.routes['POST $_root/threads/t1/notes'] = (_) => (200, {'noteId': 'N1'});
    for (var i = 0; i < 2; i++) {
      await repo.reply('t1', messageId: 'M1', body: 'Chào Hà');
      expect(sent(), {'messageId': 'M1', 'body': 'Chào Hà'});
      expect(key(), 'M1');
    }
    await repo.addNote('t1', noteId: 'N1', body: 'Gọi lại');
    expect(sent(), {'id': 'N1', 'body': 'Gọi lại'});
    expect(key(), 'N1');
  });

  test('closing sends the reason, without a key', () async {
    api.routes['POST $_root/threads/t1/close'] = (_) =>
        (200, <String, Object?>{});
    await repo.close('t1', reason: 'Đã xong việc');
    expect(sent(), {'reason': 'Đã xong việc'});
    expect(key(), isNull);
  });

  test('an answer this app cannot read is malformed', () async {
    api.routes['GET $_root/threads'] = (_) => (
      200,
      {
        'items': [
          {..._row('t1'), 'kind': 'other'},
        ],
        'next': null,
      },
    );
    await expectLater(
      repo.threads(StaffInboxFilter.awaiting),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'malformed')),
    );
  });
}
