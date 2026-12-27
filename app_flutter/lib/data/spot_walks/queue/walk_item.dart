// lib/data/spot_walks/queue/walk_item.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';

/// Where a walk on this phone stands.
enum WalkItemState {
  /// Nobody could say yet which spot it is at; not shown.
  unresolved,

  /// Waits for the user to send it.
  candidate,

  /// The user sent it; waits for the network.
  queued,

  /// The server refused the content; the user has to edit it.
  needsFix,

  /// The session ended; waits for a sign-in.
  pausedAuth;

  /// The user has not asked to send it.
  bool get isUnsent => this == unresolved || this == candidate;

  /// The walk waits for the user, who may still change it.
  bool get isEditable => this == candidate || this == needsFix;
}

/// The next sub-step of sending.
enum WalkItemStep { photo, submit }

/// The map a walk was made on, first one wins when several are open.
enum WalkSource { meetMap, spotMap, jobRoute }

/// A walk nobody sent is deleted after this long.
const walkCandidateKeep = Duration(days: 7);

/// A walk kept on this phone: `spot_walks/<clientId>/item.json`, with its
/// track in `track.jsonl` next to it.
@immutable
class WalkItem implements QueueEntry {
  const WalkItem({
    required this.clientId,
    required this.ownerUid,
    required this.createdAt,
    required this.kind,
    this.targetSpotId,
    this.targetSpotName,
    this.targetNeedsPhoto = false,
    required this.state,
    this.step = WalkItemStep.photo,
    required this.lengthM,
    this.trimHeadM = 0,
    this.trimTailM = 0,
    this.name,
    this.description,
    this.areaCode,
    this.areaName,
    this.photo,
    this.lastError,
    required this.source,
    this.attempts = 0,
    required this.nextAttemptAt,
  });

  factory WalkItem.fromJson(Map<String, Object?> j) {
    final photo = j['photo'] as Map<String, Object?>?;
    final error = j['lastError'] as Map<String, Object?>?;
    return WalkItem(
      clientId: j['clientId']! as String,
      ownerUid: j['ownerUid']! as String,
      createdAt: DateTime.parse(j['createdAt']! as String),
      kind: SpotWalkKind.values.byName(j['kind']! as String),
      targetSpotId: j['targetSpotId'] as String?,
      targetSpotName: j['targetSpotName'] as String?,
      targetNeedsPhoto: j['targetNeedsPhoto'] as bool? ?? false,
      state: WalkItemState.values.byName(j['state']! as String),
      step: WalkItemStep.values.byName(j['step']! as String),
      lengthM: (j['lengthM']! as num).toDouble(),
      trimHeadM: (j['trimHeadM'] as num?)?.toDouble() ?? 0,
      trimTailM: (j['trimTailM'] as num?)?.toDouble() ?? 0,
      name: j['name'] as String?,
      description: j['description'] as String?,
      areaCode: j['areaCode'] as String?,
      areaName: j['areaName'] as String?,
      photo: photo == null ? null : QueuedPhoto.fromJson(photo),
      lastError: error == null
          ? null
          : QueueError(
              error['code']! as String,
              field: error['field'] as String?,
            ),
      source: WalkSource.values.byName(j['source']! as String),
      attempts: (j['attempts'] as num?)?.toInt() ?? 0,
      nextAttemptAt: DateTime.parse(j['nextAttemptAt']! as String),
    );
  }

  @override
  final String clientId;
  @override
  final String ownerUid;
  @override
  final DateTime createdAt;

  /// [SpotWalkKind.newSpot] while [WalkItemState.unresolved].
  final SpotWalkKind kind;

  /// The spot a fill is about.
  final String? targetSpotId;
  final String? targetSpotName;

  /// The spot has no photo, so a fill may add one.
  final bool targetNeedsPhoto;
  final WalkItemState state;
  final WalkItemStep step;
  final double lengthM;

  /// What the user cuts from the ends before sending.
  final double trimHeadM;
  final double trimTailM;

  /// The new spot, as the user describes it.
  final String? name;
  final String? description;
  final String? areaCode;
  final String? areaName;
  final QueuedPhoto? photo;
  final QueueError? lastError;
  final WalkSource source;
  @override
  final int attempts;
  @override
  final DateTime nextAttemptAt;

  @override
  bool get isQueued => state == WalkItemState.queued;

  WalkItem copyWith({
    SpotWalkKind? kind,
    String? targetSpotId,
    String? targetSpotName,
    bool? targetNeedsPhoto,
    WalkItemState? state,
    WalkItemStep? step,
    double? lengthM,
    double? trimHeadM,
    double? trimTailM,
    String? name,
    String? description,
    String? areaCode,
    String? areaName,
    QueuedPhoto? photo,
    bool clearPhoto = false,
    QueueError? lastError,
    bool clearLastError = false,
    int? attempts,
    DateTime? nextAttemptAt,
  }) => WalkItem(
    clientId: clientId,
    ownerUid: ownerUid,
    createdAt: createdAt,
    kind: kind ?? this.kind,
    targetSpotId: targetSpotId ?? this.targetSpotId,
    targetSpotName: targetSpotName ?? this.targetSpotName,
    targetNeedsPhoto: targetNeedsPhoto ?? this.targetNeedsPhoto,
    state: state ?? this.state,
    step: step ?? this.step,
    lengthM: lengthM ?? this.lengthM,
    trimHeadM: trimHeadM ?? this.trimHeadM,
    trimTailM: trimTailM ?? this.trimTailM,
    name: name ?? this.name,
    description: description ?? this.description,
    areaCode: areaCode ?? this.areaCode,
    areaName: areaName ?? this.areaName,
    photo: clearPhoto ? null : photo ?? this.photo,
    lastError: clearLastError ? null : lastError ?? this.lastError,
    source: source,
    attempts: attempts ?? this.attempts,
    nextAttemptAt: nextAttemptAt ?? this.nextAttemptAt,
  );

  @override
  Map<String, Object?> toJson() => {
    'clientId': clientId,
    'ownerUid': ownerUid,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'kind': kind.name,
    'targetSpotId': targetSpotId,
    'targetSpotName': targetSpotName,
    'targetNeedsPhoto': targetNeedsPhoto,
    'state': state.name,
    'step': step.name,
    'lengthM': lengthM,
    'trimHeadM': trimHeadM,
    'trimTailM': trimTailM,
    'name': name,
    'description': description,
    'areaCode': areaCode,
    'areaName': areaName,
    'photo': photo?.toJson(),
    'lastError': lastError == null
        ? null
        : {'code': lastError!.code, 'field': lastError!.field},
    'source': source.name,
    'attempts': attempts,
    'nextAttemptAt': nextAttemptAt.toUtc().toIso8601String(),
  };

  List<Object?> get _props => [
    clientId,
    ownerUid,
    createdAt,
    kind,
    targetSpotId,
    targetSpotName,
    targetNeedsPhoto,
    state,
    step,
    lengthM,
    trimHeadM,
    trimTailM,
    name,
    description,
    areaCode,
    areaName,
    photo,
    lastError,
    source,
    attempts,
    nextAttemptAt,
  ];

  @override
  bool operator ==(Object other) =>
      other is WalkItem && listEquals(other._props, _props);

  @override
  int get hashCode => Object.hashAll(_props);

  /// The spot and the name say where the user walked, so they stay out.
  @override
  String toString() => 'WalkItem($clientId, ${state.name})';
}
