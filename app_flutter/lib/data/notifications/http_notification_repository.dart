// lib/data/notifications/http_notification_repository.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/notifications/app_notification.dart';
import 'package:photobooking/data/notifications/notification_repository.dart';
import 'package:photobooking/data/notifications/notification_wire.dart';

/// `NotificationRepository` over the booking-be API (#58): the inbox and its
/// unread count live on `user:<uid>:notifications`; failures leave as
/// [ApiException] with the server's code.
class HttpNotificationRepository implements NotificationRepository {
  HttpNotificationRepository(this.api, {this.channel});

  final ApiClient api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  /// The model's cursor is (time, id); the server only takes back the opaque
  /// string it sent as `next`. Each cursor handed out in a page keeps its
  /// server string here.
  final Map<NotificationCursor, String> _cursors = {};

  static const _markBatch = 100;

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  NotificationPage _toPage(Object? json) {
    final m = _object(json);
    final items = <AppNotification>[
      if (m['items'] is List)
        for (final raw in m['items'] as List)
          ?(() {
            try {
              return appNotificationFromJson(raw);
            } on ApiException {
              return null;
            }
          })(),
    ];
    final next = m['next'];
    NotificationCursor? cursor;
    if (next is String && items.isNotEmpty) {
      cursor = NotificationCursor(
        createdAt: items.last.createdAt,
        id: items.last.id,
      );
      _cursors[cursor] = next;
    }
    return NotificationPage(items: items, next: cursor);
  }

  Future<NotificationPage> _fetch(
    NotificationTab? tab,
    int limit, {
    String? after,
  }) async => _toPage(
    await api.get(
      ApiPaths.notifications,
      query: {'tab': ?tab?.name, 'limit': '$limit', 'after': ?after},
    ),
  );

  @override
  Stream<NotificationPage> watchFirstPage(
    String uid, {
    NotificationTab? tab,
    int limit = 30,
  }) => watchQuery(
    topics: ['user:$uid:notifications'],
    channel: channel,
    fetch: () => _fetch(tab, limit),
  );

  @override
  Future<NotificationPage> page(
    String uid, {
    NotificationTab? tab,
    required NotificationCursor after,
    int limit = 30,
  }) {
    final serverCursor = _cursors[after];
    // A cursor this repository never handed out cannot be sent to the server:
    // the list ends there.
    if (serverCursor == null) {
      return Future.value(const NotificationPage(items: []));
    }
    return _fetch(tab, limit, after: serverCursor);
  }

  @override
  Stream<int> watchUnreadCount(String uid) => watchQuery(
    topics: ['user:$uid:notifications'],
    channel: channel,
    fetch: () async {
      final count = _object(
        await api.get(ApiPaths.unreadNotificationCount),
      )['count'];
      return count is num ? count.toInt() : 0;
    },
  );

  @override
  Future<AppNotification?> latest(String uid) async {
    final page = await _fetch(null, 1);
    return page.items.isEmpty ? null : page.items.first;
  }

  @override
  Future<void> markRead(String uid, Iterable<String> ids) async {
    final unique = ids.where((id) => id.isNotEmpty).toSet().toList();
    for (var i = 0; i < unique.length; i += _markBatch) {
      final end = i + _markBatch < unique.length
          ? i + _markBatch
          : unique.length;
      await api.post(ApiPaths.notificationsRead, {
        'ids': unique.sublist(i, end),
      });
    }
  }

  @override
  Future<void> markAllRead() async {
    await api.post(ApiPaths.notificationsReadAll, const {});
  }

  @override
  Future<bool> targetExists(String target) async {
    final exists = _object(
      await api.get(
        ApiPaths.notificationTargetExists,
        query: {'target': target},
      ),
    )['exists'];
    return exists != false;
  }
}
