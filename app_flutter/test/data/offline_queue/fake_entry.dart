// test/data/offline_queue/fake_entry.dart
import 'package:photobooking/data/offline_queue/queue_entry.dart';

final t0 = DateTime.utc(2026, 12, 19, 8);

/// The smallest queue entry: nothing but what the core needs.
class FakeEntry implements QueueEntry {
  const FakeEntry(
    this.clientId, {
    this.ownerUid = 'u-me',
    required this.createdAt,
    this.isQueued = true,
    this.attempts = 0,
    required this.nextAttemptAt,
  });

  factory FakeEntry.at(
    String clientId, {
    String uid = 'u-me',
    int minute = 0,
    bool isQueued = true,
    int attempts = 0,
    DateTime? nextAttemptAt,
  }) => FakeEntry(
    clientId,
    ownerUid: uid,
    createdAt: t0.add(Duration(minutes: minute)),
    isQueued: isQueued,
    attempts: attempts,
    nextAttemptAt: nextAttemptAt ?? t0,
  );

  factory FakeEntry.fromJson(Map<String, Object?> j) => FakeEntry(
    j['clientId']! as String,
    ownerUid: j['ownerUid']! as String,
    createdAt: DateTime.parse(j['createdAt']! as String),
    isQueued: j['isQueued']! as bool,
    attempts: j['attempts']! as int,
    nextAttemptAt: DateTime.parse(j['nextAttemptAt']! as String),
  );

  @override
  final String clientId;
  @override
  final String ownerUid;
  @override
  final DateTime createdAt;
  @override
  final bool isQueued;
  @override
  final int attempts;
  @override
  final DateTime nextAttemptAt;

  @override
  Map<String, Object?> toJson() => {
    'clientId': clientId,
    'ownerUid': ownerUid,
    'createdAt': createdAt.toIso8601String(),
    'isQueued': isQueued,
    'attempts': attempts,
    'nextAttemptAt': nextAttemptAt.toIso8601String(),
  };
}

List<String> idsOf(Iterable<QueueEntry> items) => [
  for (final i in items) i.clientId,
];
