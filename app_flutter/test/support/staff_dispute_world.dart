// test/support/staff_dispute_world.dart
import 'package:http/http.dart' as http;

import '../data/http/mock_api.dart';
import 'staff_world.dart';

/// A row of `GET /v1/staff/disputes`.
Map<String, Object?> disputeRow(
  String id, {
  int ageHours = 38,
  bool overdue = false,
  bool awaitingStaff = false,
  bool providerSilent = false,
  bool open = true,
}) => {
  'id': id,
  'code': id.substring(id.length - 4).toUpperCase(),
  'subject': {'type': 'booking', 'title': 'Hoàng Vũ · Chụp gia đình'},
  'reason': 'not_as_sample',
  'amountHeld': 1250000,
  'openedAt': '2026-12-25T17:00:00.000Z',
  'resolvedAt': open ? null : '2026-12-27T03:30:00.000Z',
  'ageHours': ageHours,
  'overdue': overdue,
  'awaitingStaff': awaitingStaff,
  'providerSilent': providerSilent,
  'deliveryLateDays': null,
  'status': open ? 'open' : 'resolved',
};

/// `GET /v1/staff/disputes/{id}`; [summary] is what a role without
/// `dispute.view` gets.
Map<String, Object?> disputeDetail(
  Map<String, Object?> row, {
  bool summary = false,
  List<String> evidence = const ['e1', 'e2'],
  String? threadId = 't1',
  Map<String, Object?>? outcome,
  String? pendingApprovalId,
  List<Map<String, Object?>> milestones = const [
    {'index': 1, 'amount': 1250000, 'state': 'paid_out'},
    {'index': 2, 'amount': 1250000, 'state': 'disputed'},
  ],
  int alreadyRefunded = 0,
}) => {
  ...row,
  if (!summary) 'description': 'Chỉ có 18/40 ảnh, nhiều ảnh mờ.',
  if (!summary) 'evidenceFileIds': evidence,
  if (!summary && threadId != null) 'threadId': threadId,
  // Sent by the server and not read by the phone.
  'booking': {'id': 'b1', 'packageName': 'Gói kín', 'place': 'Nhà riêng'},
  'milestones': milestones,
  'alreadyRefunded': alreadyRefunded,
  'parties': {
    'customer': {'id': 'c1', 'displayName': 'Thanh Hà'},
    'provider': {'id': 'p1', 'displayName': 'Hoàng Vũ'},
  },
  'outcome': ?outcome,
  'pendingApprovalId': ?pendingApprovalId,
};

const disputeOutcomeJson = <String, Object?>{
  'kind': 'split',
  'refundPercent': 40,
  'refundAmount': 500000,
  'releaseAmount': 750000,
  'note': 'Thiếu ảnh so với gói',
  'decidedAt': '2026-12-27T03:30:00.000Z',
};

/// The server's disputes (S23.01): read only.
class FakeDisputeDesk {
  FakeDisputeDesk(this.world) {
    _on('', (r) {
      final open = r.url.queryParameters['tab'] == 'open';
      final all = [
        for (final d in disputes.values)
          if ((d['status'] == 'open') == open) d,
      ];
      final from = int.parse(r.url.queryParameters['after'] ?? '0');
      final to = from + pageSize;
      return (
        200,
        {
          'items': [...all.skip(from).take(pageSize)],
          'next': to < all.length ? '$to' : null,
        },
      );
    });
    _on('/counts', (_) {
      final open = disputes.values.where((d) => d['status'] == 'open');
      return (
        200,
        {
          'open': open.length,
          'overdue': open.where((d) => d['overdue'] == true).length,
          'awaitingStaff': open.where((d) => d['awaitingStaff'] == true).length,
        },
      );
    });
  }

  final FakeStaffWorld world;
  final disputes = <String, Map<String, Object?>>{};
  int pageSize = 20;
  bool offline = false;
  (int, String)? refuse;

  static const _root = '/v1/staff/disputes';

  void _on(String path, MockHandler handler) {
    world.api.routes['GET $_root$path'] = (request) {
      if (offline) throw http.ClientException('down');
      if (refuse case (final status, final code)?) {
        return (status, apiError(code));
      }
      return handler(request);
    };
  }

  /// A row, or a whole detail.
  void add(Map<String, Object?> dispute) {
    final id = dispute['id']! as String;
    disputes[id] = dispute;
    _on('/$id', (_) {
      final d = disputes[id]!;
      return (200, d.containsKey('milestones') ? d : disputeDetail(d));
    });
  }

  int reads(String path) =>
      world.api.calls.where((c) => c == 'GET $_root$path').length;
}
