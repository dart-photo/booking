// lib/data/viewpoints/queue/queue_item.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/viewpoints/viewpoint.dart';

/// A new viewpoint, or changes to one already on the server.
enum QueueKind { create, edit }

/// The next sub-step to run; each one is persisted before the next starts.
enum QueueStep { photos, create, patch, submit, done }

/// Why an item is (not) being sent.
enum QueueState {
  /// Waiting to be sent.
  queued,

  /// A "Lưu nháp" without a photo or a valid name: never sent (D10).
  localOnly,

  /// The server refused the content; the collector has to edit it.
  needsFix,

  /// The session ended; waits for a sign-in.
  pausedAuth,

  /// The server asked for a step-up (MFA).
  pausedMfa,

  /// The account is no longer on the collector team.
  pausedForbidden,
}

T _enum<T extends Enum>(List<T> values, Object? name) => values.firstWhere(
  (v) => v.name == name,
  orElse: () => throw FormatException('enum $name'),
);

DateTime? _time(Object? v) => v == null ? null : DateTime.parse(v as String);

/// A photo of a queued capture: the JPEG `p<n>.jpg` in the item folder and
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

/// One capture (or edit) waiting to reach the server, stored as
/// `viewpoint_queue/<clientId>/item.json`.
@immutable
class QueueItem {
  const QueueItem({
    required this.clientId,
    required this.ownerUid,
    required this.kind,
    required this.spotId,
    required this.spotName,
    this.viewpointId,
    this.version,
    required this.fields,
    this.keptPhotos = const [],
    required this.photos,
    required this.submit,
    this.frozenBody,
    required this.step,
    required this.state,
    this.attempts = 0,
    required this.nextAttemptAt,
    this.lastError,
    this.notReadyCount = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  factory QueueItem.fromJson(Map<String, Object?> j) {
    final error = j['lastError'] as Map<String, Object?>?;
    return QueueItem(
      clientId: j['clientId']! as String,
      ownerUid: j['ownerUid']! as String,
      kind: _enum(QueueKind.values, j['kind']),
      spotId: j['spotId']! as String,
      spotName: j['spotName']! as String,
      viewpointId: j['viewpointId'] as String?,
      version: (j['version'] as num?)?.toInt(),
      fields: ViewpointFields.fromJson(j['fields']! as Map<String, Object?>),
      keptPhotos: [
        for (final p in (j['keptPhotos'] as List? ?? const []))
          PhotoRef(
            fileId: (p as Map)['fileId']! as String,
            headingDeg: (p['headingDeg'] as num?)?.toInt(),
            capturedAt: DateTime.parse(p['capturedAt']! as String),
          ),
      ],
      photos: [
        for (final p in j['photos']! as List)
          QueuedPhoto.fromJson((p as Map).cast<String, Object?>()),
      ],
      submit: j['submit']! as bool,
      frozenBody: (j['frozenBody'] as Map?)?.cast<String, Object?>(),
      step: _enum(QueueStep.values, j['step']),
      state: _enum(QueueState.values, j['state']),
      attempts: (j['attempts'] as num?)?.toInt() ?? 0,
      nextAttemptAt: DateTime.parse(j['nextAttemptAt']! as String),
      lastError: error == null
          ? null
          : QueueError(
              error['code']! as String,
              field: error['field'] as String?,
            ),
      notReadyCount: (j['notReadyCount'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(j['createdAt']! as String),
      updatedAt: DateTime.parse(j['updatedAt']! as String),
    );
  }

  /// ULID made on the device; the create body `clientId` and its
  /// `Idempotency-Key`, and the folder name.
  final String clientId;
  final String ownerUid;
  final QueueKind kind;
  final String spotId;
  final String spotName;

  /// Known once the create went through (always set for an edit).
  final String? viewpointId;
  final int? version;
  final ViewpointFields fields;

  /// Photos already on the server that an edit keeps (they go first).
  final List<PhotoRef> keptPhotos;

  /// New photos, uploaded in order.
  final List<QueuedPhoto> photos;

  /// "Gửi duyệt" (true) or a valid "Lưu nháp" (false).
  final bool submit;

  /// The create body exactly as first sent, so a replay of the same
  /// `Idempotency-Key` sends the same bytes; cleared by [edited].
  final Map<String, Object?>? frozenBody;
  final QueueStep step;
  final QueueState state;

  /// Network-class failures in a row (drives the backoff).
  final int attempts;
  final DateTime nextAttemptAt;
  final QueueError? lastError;

  /// `submit` answers `not_ready` while photos are processing.
  final int notReadyCount;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// `ảnh {done}/{total}` while the photos upload; null at the other steps
  /// (S29.10 shows "đang tạo" / "đang gửi" from [step]).
  ({int done, int total})? get photoProgress => step == QueueStep.photos
      ? (done: photos.where((p) => p.completed).length, total: photos.length)
      : null;

  /// The photo list a create or PATCH sends: kept photos, then the new ones
  /// in order (only meaningful once every new photo is completed).
  List<PhotoRef> get photoRefs => [
    ...keptPhotos,
    for (final p in photos)
      if (p.fileId != null)
        PhotoRef(
          fileId: p.fileId!,
          headingDeg: p.headingDeg,
          capturedAt: p.capturedAt,
        ),
  ];

  /// The collector fixed the content of a `needsFix` (or local) item: new
  /// [fields] are sent under the same [clientId], with a fresh body.
  QueueItem edited(ViewpointFields fields, {required DateTime now}) =>
      QueueItem(
        clientId: clientId,
        ownerUid: ownerUid,
        kind: kind,
        spotId: spotId,
        spotName: spotName,
        viewpointId: viewpointId,
        version: version,
        fields: fields,
        keptPhotos: keptPhotos,
        photos: photos,
        submit: submit,
        step: QueueStep.photos,
        state: QueueState.queued,
        nextAttemptAt: now,
        createdAt: createdAt,
        updatedAt: now,
      );

  QueueItem copyWith({
    QueueKind? kind,
    String? viewpointId,
    int? version,
    ViewpointFields? fields,
    List<PhotoRef>? keptPhotos,
    List<QueuedPhoto>? photos,
    bool? submit,
    Map<String, Object?>? frozenBody,
    bool clearFrozenBody = false,
    QueueStep? step,
    QueueState? state,
    int? attempts,
    DateTime? nextAttemptAt,
    QueueError? lastError,
    bool clearLastError = false,
    int? notReadyCount,
    DateTime? updatedAt,
  }) => QueueItem(
    clientId: clientId,
    ownerUid: ownerUid,
    kind: kind ?? this.kind,
    spotId: spotId,
    spotName: spotName,
    viewpointId: viewpointId ?? this.viewpointId,
    version: version ?? this.version,
    fields: fields ?? this.fields,
    keptPhotos: keptPhotos ?? this.keptPhotos,
    photos: photos ?? this.photos,
    submit: submit ?? this.submit,
    frozenBody: clearFrozenBody ? null : frozenBody ?? this.frozenBody,
    step: step ?? this.step,
    state: state ?? this.state,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
    lastError: clearLastError ? null : lastError ?? this.lastError,
    notReadyCount: notReadyCount ?? this.notReadyCount,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );

  Map<String, Object?> toJson() => {
    'clientId': clientId,
    'ownerUid': ownerUid,
    'kind': kind.name,
    'spotId': spotId,
    'spotName': spotName,
    'viewpointId': viewpointId,
    'version': version,
    'fields': fields.toJson(),
    'keptPhotos': [
      for (final p in keptPhotos)
        {
          'fileId': p.fileId,
          'headingDeg': p.headingDeg,
          'capturedAt': p.capturedAt.toUtc().toIso8601String(),
        },
    ],
    'photos': [for (final p in photos) p.toJson()],
    'submit': submit,
    'frozenBody': frozenBody,
    'step': step.name,
    'state': state.name,
    'attempts': attempts,
    'nextAttemptAt': nextAttemptAt.toUtc().toIso8601String(),
    'lastError': lastError == null
        ? null
        : {'code': lastError!.code, 'field': lastError!.field},
    'notReadyCount': notReadyCount,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  List<Object?> get _props => [
    clientId,
    ownerUid,
    kind,
    spotId,
    spotName,
    viewpointId,
    version,
    fields,
    Object.hashAll(keptPhotos),
    keptPhotos.length,
    Object.hashAll(photos),
    photos.length,
    submit,
    step,
    state,
    attempts,
    nextAttemptAt,
    lastError,
    notReadyCount,
    createdAt,
    updatedAt,
  ];

  @override
  bool operator ==(Object other) =>
      other is QueueItem &&
      listEquals(other._props, _props) &&
      listEquals(other.keptPhotos, keptPhotos) &&
      listEquals(other.photos, photos) &&
      _deepEquals(other.frozenBody, frozenBody);

  @override
  int get hashCode => Object.hashAll(_props);

  @override
  String toString() => 'QueueItem($clientId, $step, $state)';
}

bool _deepEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    return a.length == b.length &&
        a.keys.every((k) => b.containsKey(k) && _deepEquals(a[k], b[k]));
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}
