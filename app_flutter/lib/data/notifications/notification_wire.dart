// lib/data/notifications/notification_wire.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/notifications/app_notification.dart';
import 'package:photobooking/data/notifications/notification_prefs.dart';

/// JSON of the booking-be notification contract (#58) to and from the app
/// models. Times are ISO-8601 UTC.

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

String? _str(Object? v) => v is String && v.isNotEmpty ? v : null;

DateTime? _time(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;

/// A `Notification` of the contract; malformed when it has no id, title,
/// category or time (the Firestore mapper skips such a row too).
AppNotification appNotificationFromJson(Object? json) {
  final m = _map(json);
  final id = _str(m['id']);
  final title = _str(m['title']);
  final category = NotificationCategory.tryParse(m['category']);
  final createdAt = _time(m['createdAt']);
  if (id == null || title == null || category == null || createdAt == null) {
    _malformed();
  }
  final rawActors = m['actors'];
  final count = m['count'];
  return AppNotification(
    id: id,
    type: _str(m['type']) ?? '',
    tab: NotificationTab.fromCode(m['tab']),
    category: category,
    title: title,
    body: m['body'] is String ? m['body'] as String : '',
    target: m['target'] is String ? m['target'] as String : '',
    createdAt: createdAt,
    readAt: _time(m['readAt']),
    actors: [
      if (rawActors is List)
        for (final a in rawActors)
          if (a is Map && _str(a['name']) != null)
            NotificationActor(
              id: _str(a['id']) ?? '',
              name: a['name'] as String,
              avatarUrl: _str(a['avatarUrl']),
            ),
    ],
    count: count is num && count >= 1 ? count.toInt() : 1,
    thumbUrl: _str(m['thumbUrl']),
  );
}

/// The row as the server sends it (for tests and fixtures; the app never
/// writes a row).
Map<String, Object?> appNotificationToJson(AppNotification n) => {
  'id': n.id,
  'type': n.type,
  'tab': n.tab.name,
  'category': n.category.name,
  'title': n.title,
  'body': n.body,
  'target': n.target,
  'createdAt': n.createdAt.toUtc().toIso8601String(),
  'readAt': n.readAt?.toUtc().toIso8601String(),
  'actors': [
    for (final a in n.actors)
      {'id': a.id, 'name': a.name, 'avatarUrl': a.avatarUrl},
  ],
  'count': n.count,
  'thumbUrl': n.thumbUrl,
};

NotificationPrefs notificationPrefsFromJson(Object? json) =>
    NotificationPrefs.fromMap(_map(json));

/// Body of `PUT /v1/me/notification-prefs`: all seven channels, quiet hours
/// and reminders.
Map<String, Object?> notificationPrefsToJson(NotificationPrefs prefs) =>
    prefs.toMap();
