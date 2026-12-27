// lib/data/offline_queue/queue_entry.dart
import 'package:flutter/foundation.dart';

/// What the shared queue core needs to know of an item waiting to be sent.
/// An implementation is an immutable value, stored as `item.json`.
abstract interface class QueueEntry {
  /// ULID made on the device; also the folder name.
  String get clientId;
  String get ownerUid;
  DateTime get createdAt;

  /// Waiting to be sent (not a draft, refused or paused).
  bool get isQueued;

  /// Network-class failures in a row (drives the backoff).
  int get attempts;
  DateTime get nextAttemptAt;
  Map<String, Object?> toJson();
}

DateTime? _time(Object? v) => v == null ? null : DateTime.parse(v as String);

/// A photo of a queued item: the JPEG `p<n>.jpg` in the item folder and
/// how far its upload went.
@immutable
class QueuedPhoto {
  const QueuedPhoto({
    required this.n,
    required this.fileName,
    required this.sizeBytes,
    this.headingDeg,
    required this.capturedAt,
    this.fileId,
    this.fileAttempt = 0,
    this.presignedAt,
    this.uploaded = false,
    this.completed = false,
  });

  factory QueuedPhoto.fromJson(Map<String, Object?> j) => QueuedPhoto(
    n: (j['n']! as num).toInt(),
    fileName: j['fileName']! as String,
    sizeBytes: (j['sizeBytes']! as num).toInt(),
    headingDeg: (j['headingDeg'] as num?)?.toInt(),
    capturedAt: DateTime.parse(j['capturedAt']! as String),
    fileId: j['fileId'] as String?,
    fileAttempt: (j['fileAttempt'] as num?)?.toInt() ?? 0,
    presignedAt: _time(j['presignedAt']),
    uploaded: j['uploaded'] as bool? ?? false,
    completed: j['completed'] as bool? ?? false,
  );

  /// Position among the item's new photos; also the file name suffix.
  final int n;
  final String fileName;
  final int sizeBytes;
  final int? headingDeg;
  final DateTime capturedAt;

  /// The server file (`POST /v1/files`), once created.
  final String? fileId;

  /// Suffix of the file's idempotency key; bumped when a presign expired.
  final int fileAttempt;
  final DateTime? presignedAt;

  /// The store POST answered 2xx.
  final bool uploaded;

  /// `complete` answered `processing` or `ready`.
  final bool completed;

  QueuedPhoto copyWith({
    String? fileId,
    bool clearFileId = false,
    int? fileAttempt,
    DateTime? presignedAt,
    bool? uploaded,
    bool? completed,
  }) => QueuedPhoto(
    n: n,
    fileName: fileName,
    sizeBytes: sizeBytes,
    headingDeg: headingDeg,
    capturedAt: capturedAt,
    fileId: clearFileId ? null : fileId ?? this.fileId,
    fileAttempt: fileAttempt ?? this.fileAttempt,
    presignedAt: clearFileId ? null : presignedAt ?? this.presignedAt,
    uploaded: uploaded ?? this.uploaded,
    completed: completed ?? this.completed,
  );

  Map<String, Object?> toJson() => {
    'n': n,
    'fileName': fileName,
    'sizeBytes': sizeBytes,
    'headingDeg': headingDeg,
    'capturedAt': capturedAt.toUtc().toIso8601String(),
    'fileId': fileId,
    'fileAttempt': fileAttempt,
    'presignedAt': presignedAt?.toUtc().toIso8601String(),
    'uploaded': uploaded,
    'completed': completed,
  };

  List<Object?> get _props => [
    n,
    fileName,
    sizeBytes,
    headingDeg,
    capturedAt,
    fileId,
    fileAttempt,
    presignedAt,
    uploaded,
    completed,
  ];

  @override
  bool operator ==(Object other) =>
      other is QueuedPhoto && listEquals(other._props, _props);

  @override
  int get hashCode => Object.hashAll(_props);
}

/// The server's error code (and blamed form field) that stopped an item.
@immutable
class QueueError {
  const QueueError(this.code, {this.field});

  final String code;
  final String? field;

  @override
  bool operator ==(Object other) =>
      other is QueueError && other.code == code && other.field == field;

  @override
  int get hashCode => Object.hash(code, field);

  @override
  String toString() => 'QueueError($code, $field)';
}
