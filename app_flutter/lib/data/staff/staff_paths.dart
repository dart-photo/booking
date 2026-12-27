// lib/data/staff/staff_paths.dart

String _seg(String id) => Uri.encodeComponent(id);

/// Contract paths of the in-app back office (S23). Only what the phone may do
/// is declared here; the rest stays on the dashboard, and
/// `staff_operations_test.dart` fails when one of those is added.
abstract final class StaffPaths {
  static const me = '/v1/staff/me';
  static const queues = '/v1/staff/overview/queues';

  // S23.06
  static const supportCounts = '/v1/staff/support/counts';
  static const supportThreads = '/v1/staff/support/threads';
  static String supportThread(String id) => '$supportThreads/${_seg(id)}';
  static String supportAssign(String id) => '${supportThread(id)}/assign';
  static String supportReply(String id) => '${supportThread(id)}/reply';
  static String supportNotes(String id) => '${supportThread(id)}/notes';
  static String supportClose(String id) => '${supportThread(id)}/close';

  // S23.05; a target key looks like `message:<chatId>~<id>`.
  static const reports = '/v1/staff/reports';
  static String report(String targetKey) => '$reports/${_seg(targetKey)}';
  static String reportContext(String targetKey) =>
      '${report(targetKey)}/context';
  static String reportDecide(String targetKey) => '${report(targetKey)}/decide';

  // S23.01: read only.
  static const disputes = '/v1/staff/disputes';
  static const disputeCounts = '/v1/staff/disputes/counts';
  static String dispute(String id) => '$disputes/${_seg(id)}';

  // S23.07
  static const awards = '/v1/staff/awards';
  static const awardCounts = '/v1/staff/awards/counts';
  static String award(String id) => '$awards/${_seg(id)}';
  static String awardReview(String id) => '${award(id)}/review';

  // S23.02: read and hold.
  static const payouts = '/v1/staff/payouts';
  static const payoutCounts = '/v1/staff/payouts/counts';
  static String payout(String id) => '$payouts/${_seg(id)}';
  static String payoutHold(String id) => '${payout(id)}/hold';

  // S23.03: read only.
  static const refunds = '/v1/staff/refunds';
  static const refundCounts = '/v1/staff/refunds/counts';
  static String refund(String id) => '$refunds/${_seg(id)}';

  // S23.04: the list only, never one person's documents.
  static const verifications = '/v1/staff/verifications';
  static const verificationCounts = '/v1/staff/verifications/counts';

  /// Only for the kinds of `StaffFileKind`.
  static const fileUrls = '/v1/staff/platform/file-urls';
}

/// Appended to `apiOperations` in wire.dart (the drift test checks each
/// against the contract).
const staffOperations = <(String, String)>[
  ('GET', '/v1/staff/me'),
  ('GET', '/v1/staff/overview/queues'),
  ('GET', '/v1/staff/support/counts'),
  ('GET', '/v1/staff/support/threads'),
  ('GET', '/v1/staff/support/threads/{id}'),
  ('POST', '/v1/staff/support/threads/{id}/assign'),
  ('POST', '/v1/staff/support/threads/{id}/reply'),
  ('POST', '/v1/staff/support/threads/{id}/notes'),
  ('POST', '/v1/staff/support/threads/{id}/close'),
  ('GET', '/v1/staff/reports'),
  ('GET', '/v1/staff/reports/{targetKey}'),
  ('GET', '/v1/staff/reports/{targetKey}/context'),
  ('POST', '/v1/staff/reports/{targetKey}/decide'),
  ('GET', '/v1/staff/disputes'),
  ('GET', '/v1/staff/disputes/counts'),
  ('GET', '/v1/staff/disputes/{id}'),
  ('GET', '/v1/staff/awards'),
  ('GET', '/v1/staff/awards/counts'),
  ('GET', '/v1/staff/awards/{awardId}'),
  ('POST', '/v1/staff/awards/{awardId}/review'),
  ('GET', '/v1/staff/payouts'),
  ('GET', '/v1/staff/payouts/counts'),
  ('GET', '/v1/staff/payouts/{payoutId}'),
  ('POST', '/v1/staff/payouts/{payoutId}/hold'),
  ('GET', '/v1/staff/refunds'),
  ('GET', '/v1/staff/refunds/counts'),
  ('GET', '/v1/staff/refunds/{refundId}'),
  ('GET', '/v1/staff/verifications'),
  ('GET', '/v1/staff/verifications/counts'),
  ('POST', '/v1/staff/platform/file-urls'),
];
