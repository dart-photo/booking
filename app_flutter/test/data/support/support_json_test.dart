// be#55 Task 15: SupportThread and SupportMessage read the wire shapes
// SupportThreadView and SupportMessageView.
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/support/support_thread.dart';

import '../http/contract_schema.dart';

Map<String, dynamic> get _help =>
    ((contractWorld['delivery'] as Map)['support'] as Map)['helpThread']
        as Map<String, dynamic>;

Map<String, dynamic> _thread() => {
  'id': 'help_${_help['ownerId']}',
  'kind': 'help',
  'disputeId': null,
  'status': 'open',
  'lastMessageAt': '2026-11-02T08:00:00.000Z',
  'lastMessagePreview': 'Chào bạn',
  'lastSenderRole': 'staff',
  'createdAt': '2026-11-01T08:00:00.000Z',
  'updatedAt': '2026-11-02T08:00:00.000Z',
};

Map<String, dynamic> _message(int i) {
  final m = (_help['messages'] as List)[i] as Map<String, dynamic>;
  return {
    'id': m['id'],
    'threadId': 'help_${_help['ownerId']}',
    'senderId': m['from'] == 'owner' ? _help['ownerId'] : null,
    'senderRole': m['from'] == 'owner' ? 'customer' : 'staff',
    'senderName': m['from'] == 'owner' ? 'Lan' : 'Hỗ trợ',
    'body': m['body'],
    'createdAt': '2026-11-02T08:00:00.000Z',
  };
}

void main() {
  test('SupportThread.fromJson of the world help thread', () {
    final json = _thread();
    golden(json, 'SupportThreadView');
    final t = SupportThread.fromJson(json);
    expect(t.id, 'help_ctr_customer');
    expect(t.kind, SupportThreadKind.help);
    expect(t.status, 'open');
    expect(t.lastSenderRole, SupportSenderRole.staff);
    expect(t.lastMessageAt!.isUtc, isTrue);
    expect(t.createdAt, DateTime.utc(2026, 11, 1, 8));
    expect(t.disputeId, isNull);
  });

  test('a dispute thread with no message yet', () {
    final t = SupportThread.fromJson({
      ..._thread(),
      'id': 'dispute_d1',
      'kind': 'dispute',
      'disputeId': 'd1',
      'lastMessageAt': null,
      'lastMessagePreview': null,
      'lastSenderRole': null,
    });
    expect(t.kind, SupportThreadKind.dispute);
    expect(t.disputeId, 'd1');
    expect(t.lastMessageAt, isNull);
    expect(t.lastSenderRole, isNull);
  });

  test('SupportMessage.fromJson: the customer and the staff message', () {
    final own = _message(0);
    final staff = _message(1);
    golden({'items': [own, staff], 'next': null}, 'SupportMessageList');
    final a = SupportMessage.fromJson(own);
    expect(a.senderRole, SupportSenderRole.customer);
    expect(a.senderId, 'ctr_customer');
    expect(a.createdAt.isUtc, isTrue);
    final b = SupportMessage.fromJson(staff);
    expect(b.senderRole, SupportSenderRole.staff);
    expect(b.senderId, isNull);
    expect(b.senderName, 'Hỗ trợ');
    expect(b.body, contains('1-3 ngày'));
  });

  test('a missing required field is malformed', () {
    final json = _message(0)..remove('body');
    expect(() => SupportMessage.fromJson(json), throwsA(isA<ApiException>()));
    final t = _thread()..remove('status');
    expect(() => SupportThread.fromJson(t), throwsA(isA<ApiException>()));
  });
}
