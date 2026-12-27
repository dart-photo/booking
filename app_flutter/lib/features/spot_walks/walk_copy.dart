// lib/features/spot_walks/walk_copy.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// `640 m`, from a kilometre up `1,1 km`.
String walkLength(double m) {
  final rounded = m.round();
  return rounded < 1000 ? '$rounded m' : formatDistance(m / 1000);
}

/// Why the server refused or removed a walk (S29.16).
String walkReasonText(AppLocalizations l, SpotWalkReason reason) =>
    switch (reason) {
      SpotWalkReason.tooShort => l.s2916_reasonTooShort,
      SpotWalkReason.poorGps => l.s2916_reasonPoorGps,
      SpotWalkReason.notWalking => l.s2916_reasonNotWalking,
      SpotWalkReason.tooLarge => l.s2916_reasonTooLarge,
      SpotWalkReason.outsideArea => l.s2916_reasonOutsideArea,
      SpotWalkReason.alreadyExists => l.s2916_reasonAlreadyExists,
      SpotWalkReason.contentNotAllowed => l.s2916_reasonContent,
      SpotWalkReason.notPublicPlace => l.s2916_reasonNotPublic,
      SpotWalkReason.other => l.s2916_reasonOther,
    };

/// A field of S29.15 the server may refuse.
enum WalkField { name, description, area, photo }

/// The field [error] is about; null when it is about the walk as a whole.
WalkField? walkErrorField(QueueError? error) => switch (error?.field) {
  'name' => WalkField.name,
  'description' => WalkField.description,
  'areaCode' => WalkField.area,
  'coverFileId' => WalkField.photo,
  final f? when f.startsWith('photos.') => WalkField.photo,
  _ => null,
};

/// What stopped a walk from being sent.
String walkErrorText(AppLocalizations l, QueueError error) =>
    switch (error.code) {
      'phone_required' => l.s2915_errPhone,
      'not_eligible' => l.s2915_errOff,
      'not_found' => l.s2915_errSpotGone,
      'contact_leak' => l.fieldErrContactLeak,
      _ => switch (walkErrorField(error)) {
        WalkField.photo => l.s2915_photoBad,
        null => l.s2915_errOther,
        _ => l.s2915_errField,
      },
    };

/// What a published walk earns. Null while unknown and when the server gives
/// no rewards; the server alone decides who gets one.
String? walkRewardText(AppLocalizations l, MyFeeRewards? rewards) {
  if (rewards == null || !rewards.enabled) return null;
  if (rewards.monthFull) return l.s2915_rewardFull;
  if (rewards.active) return l.s2915_reward;
  return '${l.s2915_reward} ${l.s2915_rewardFeeOff}';
}
