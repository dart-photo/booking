// lib/features/spot_walks/walk_prompt_gate.dart
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';

/// How long "Bỏ" keeps a spot from being asked about again.
const walkSkipFor = Duration(days: 30);

String walkPromptedKey(String uid) => 'walkPrompted.$uid';
String walkSkipKey(String uid) => 'walkSkip.$uid';

final walkPromptGateProvider = Provider<WalkPromptGate>(WalkPromptGate.new);

/// Whether the user may be asked about a walk: only after S29.07, once per
/// Vietnam day, and not about a spot they turned down.
class WalkPromptGate {
  WalkPromptGate(this._ref);

  final Ref _ref;

  DateTime get _now => _ref.read(clockProvider)();

  bool allows(WalkItem item) {
    if (item.source != WalkSource.spotMap ||
        item.state != WalkItemState.candidate) {
      return false;
    }
    final asked = _ref
        .read(sharedPreferencesProvider)
        .getString(walkPromptedKey(item.ownerUid));
    if (asked == vnDateKey(_now)) return false;
    return !_skips(item.ownerUid).containsKey(item.targetSpotId);
  }

  /// The user was asked today.
  Future<void> asked(String uid) => _ref
      .read(sharedPreferencesProvider)
      .setString(walkPromptedKey(uid), vnDateKey(_now));

  /// The user turned [item] down. A new place has no spot to remember.
  Future<void> skip(WalkItem item) async {
    final spotId = item.targetSpotId;
    if (item.kind != SpotWalkKind.fillGap || spotId == null) return;
    final skips = _skips(item.ownerUid)..[spotId] = _now.add(walkSkipFor);
    await _ref
        .read(sharedPreferencesProvider)
        .setString(
          walkSkipKey(item.ownerUid),
          jsonEncode({
            for (final e in skips.entries)
              e.key: e.value.toUtc().toIso8601String(),
          }),
        );
  }

  /// The spots not to ask about, by when that ends.
  Map<String, DateTime> _skips(String uid) {
    final raw = _ref
        .read(sharedPreferencesProvider)
        .getString(walkSkipKey(uid));
    if (raw == null) return {};
    try {
      final json = jsonDecode(raw) as Map<String, Object?>;
      return {
        for (final e in json.entries)
          if (DateTime.tryParse('${e.value}') case final until?
              when until.isAfter(_now))
            e.key: until,
      };
    } on Object {
      return {};
    }
  }
}
