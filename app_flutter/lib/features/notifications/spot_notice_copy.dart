// lib/features/notifications/spot_notice_copy.dart
import 'package:photobooking/l10n/app_localizations.dart';

/// The S17 copy of the two saved-spot notices (be#63), word for word what
/// booking-be `renderNotification` writes (packages/domain/src/
/// notification_render.ts). The server sends each row already rendered; this
/// keeps the same wording in `app_vi.arb` for anything the app renders itself.
///
/// [content] is the notice content on the wire:
/// `{type: 'spot_in_season', spotId, name, more}` or
/// `{type: 'spot_weekend_providers', spotId, name, providers, more}`.
/// Null for any other type or without a spot name.
({String title, String body})? spotNoticeCopy(
  AppLocalizations l,
  Map<String, Object?> content,
) {
  final name = content['name'];
  if (name is! String || name.isEmpty) return null;
  int count(String key) {
    final v = content[key];
    return v is num && v > 0 ? v.toInt() : 0;
  }

  final spotNames = l.notifSpotNames(name, count('more'));
  return switch (content['type']) {
    'spot_in_season' => (
      title: l.notifSpotInSeasonTitle(spotNames),
      body: l.notifSpotInSeasonBody,
    ),
    'spot_weekend_providers' => (
      title: l.notifSpotWeekendTitle(count('providers'), spotNames),
      body: l.notifSpotWeekendBody,
    ),
    _ => null,
  };
}
