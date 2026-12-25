// lib/data/notifications/http_notification_prefs_repository.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/notifications/notification_prefs.dart';
import 'package:photobooking/data/notifications/notification_prefs_repository.dart';
import 'package:photobooking/data/notifications/notification_wire.dart';

/// `NotificationPrefsRepository` over the booking-be API (#58): the prefs live
/// on `user:<uid>:notification_prefs` (an underscore: the server's topic
/// grammar has no `-` there); there is no local cache, so `fromCache` is false.
class HttpNotificationPrefsRepository implements NotificationPrefsRepository {
  HttpNotificationPrefsRepository(this.api, {this.channel});

  final ApiClient api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  @override
  Stream<PrefsSnapshot> watch(String uid) => watchQuery(
    topics: ['user:$uid:notification_prefs'],
    channel: channel,
    fetch: () async => PrefsSnapshot(
      notificationPrefsFromJson(await api.get(ApiPaths.notificationPrefs)),
    ),
  );

  @override
  Future<void> save(String uid, NotificationPrefs prefs) async {
    await api.put(ApiPaths.notificationPrefs, notificationPrefsToJson(prefs));
  }
}
