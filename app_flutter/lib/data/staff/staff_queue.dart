// lib/data/staff/staff_queue.dart
import 'package:flutter/foundation.dart' show immutable;

import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_json.dart';

/// One card of `GET /v1/staff/overview/queues`, under the server's own id.
/// The title, icon and link it carries are the dashboard's, so they are not
/// read.
@immutable
class StaffQueueCard {
  const StaffQueueCard({
    required this.id,
    this.open = 0,
    this.late = 0,
    this.oldestAt,
    this.failed = false,
  });

  factory StaffQueueCard.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffQueueCard(
      id: j.str('id'),
      open: j.integer('open'),
      late: j.integer('late'),
      oldestAt: j.optTime('oldestAt'),
      failed: j.boolean('error'),
    );
  }

  final String id;
  final int open;
  final int late;

  /// UTC.
  final DateTime? oldestAt;

  /// The server could not count this queue; its numbers mean nothing.
  final bool failed;
}

/// One row of S23.09.
@immutable
class StaffQueueCount {
  const StaffQueueCount({
    required this.queue,
    this.open = 0,
    this.late = 0,
    this.oldestAt,
    this.failed = false,
  });

  final StaffQueue queue;

  /// How many items wait. When [failed], only those that could be counted.
  final int open;
  final int late;

  /// UTC, never later than the `now` the rows were made with.
  final DateTime? oldestAt;

  /// At least one card of this queue could not be counted.
  final bool failed;
}

/// Two cards make one queue on the phone; an id missing here has no screen in
/// the app.
const _queueOfCard = <String, StaffQueue>{
  'support_awaiting': StaffQueue.inbox,
  'reports_open': StaffQueue.reports,
  'disputes_open': StaffQueue.disputes,
  'awards_pending': StaffQueue.awards,
  'payouts_waiting': StaffQueue.payouts,
  'refunds_failed': StaffQueue.refunds,
  'verifications_identity': StaffQueue.verifications,
  'verifications_business': StaffQueue.verifications,
};

/// The rows [role] sees, most urgent first: overdue work, then the oldest
/// item, then the order of [StaffQueue]. A card that is unknown or not for
/// [role] is dropped even when the server sent it, and a queue without a card
/// has no row.
List<StaffQueueCount> staffQueueRows(
  Iterable<StaffQueueCard> items,
  BackOfficeRole role,
  DateTime now,
) {
  final allowed = staffQueuesOf(role);
  final rows = <StaffQueue, StaffQueueCount>{};
  for (final card in items) {
    final queue = _queueOfCard[card.id];
    if (queue == null || !allowed.contains(queue)) continue;
    final before = rows[queue] ?? StaffQueueCount(queue: queue);
    rows[queue] = StaffQueueCount(
      queue: queue,
      open: before.open + (card.failed ? 0 : card.open),
      late: before.late + (card.failed ? 0 : card.late),
      oldestAt: _earlier(before.oldestAt, card.failed ? null : card.oldestAt),
      failed: before.failed || card.failed,
    );
  }
  // A phone clock behind the server's must not make a wait negative.
  DateTime? waitingSince(StaffQueueCount row) =>
      row.oldestAt == null ? null : _earlier(row.oldestAt, now);
  return [
    for (final row in rows.values)
      StaffQueueCount(
        queue: row.queue,
        open: row.open,
        late: row.late,
        oldestAt: waitingSince(row),
        failed: row.failed,
      ),
  ]..sort(_byUrgency);
}

DateTime? _earlier(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a ?? b;
  return b.isBefore(a) ? b : a;
}

int _byUrgency(StaffQueueCount a, StaffQueueCount b) {
  if ((a.late > 0) != (b.late > 0)) return a.late > 0 ? -1 : 1;
  final (x, y) = (a.oldestAt, b.oldestAt);
  final byAge = switch ((x, y)) {
    (final x?, final y?) => x.compareTo(y),
    (null, null) => 0,
    (null, _) => 1,
    (_, null) => -1,
  };
  return byAge != 0 ? byAge : a.queue.index.compareTo(b.queue.index);
}
