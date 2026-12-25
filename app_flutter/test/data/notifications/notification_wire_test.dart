import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/notifications/app_notification.dart';
import 'package:photobooking/data/notifications/notification_prefs.dart';
import 'package:photobooking/data/notifications/notification_wire.dart';

void main() {
  final created = DateTime.utc(2026, 11, 20, 8, 30);
  final read = DateTime.utc(2026, 11, 21, 9);

  final full = AppNotification(
    id: 'g_chat_c1',
    type: 'chat_message',
    tab: NotificationTab.activity,
    category: NotificationCategory.chat,
    title: 'Tin nhắn mới',
    body: 'Xin chào',
    target: '/chat/c1',
    createdAt: created,
    readAt: read,
    actors: const [
      NotificationActor(id: 'u2', name: 'An', avatarUrl: 'https://cdn.test/a'),
      NotificationActor(id: 'u3', name: 'Bình'),
    ],
    count: 3,
    thumbUrl: 'https://cdn.test/t.jpg',
  );

  void expectSame(AppNotification a, AppNotification b) {
    expect(a.id, b.id);
    expect(a.type, b.type);
    expect(a.tab, b.tab);
    expect(a.category, b.category);
    expect(a.title, b.title);
    expect(a.body, b.body);
    expect(a.target, b.target);
    expect(a.createdAt, b.createdAt);
    expect(a.readAt, b.readAt);
    expect(a.count, b.count);
    expect(a.thumbUrl, b.thumbUrl);
    expect(
      [for (final x in a.actors) (x.id, x.name, x.avatarUrl)],
      [for (final x in b.actors) (x.id, x.name, x.avatarUrl)],
    );
  }

  test('AppNotification round trips every field, times in UTC', () {
    final back = appNotificationFromJson(appNotificationToJson(full));
    expectSame(back, full);
    expect(back.createdAt.isUtc, isTrue);
    expect(back.unread, isFalse);
  });

  test('a row without readAt, actors or thumb reads as unread, count 1', () {
    final n = appNotificationFromJson({
      'id': 'n1',
      'type': 'booking_accepted',
      'tab': 'system',
      'category': 'booking',
      'title': 't',
      'body': '',
      'target': '/b/b1',
      'createdAt': created.toIso8601String(),
      'readAt': null,
      'actors': <Object?>[],
      'count': 1,
      'thumbUrl': null,
    });
    expect(n.unread, isTrue);
    expect(n.actors, isEmpty);
    expect(n.thumbUrl, isNull);
    expect(n.count, 1);
  });

  test('a row with no id, title or time is malformed', () {
    expect(
      () => appNotificationFromJson({'id': 'x'}),
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          ApiException.malformed,
        ),
      ),
    );
  });

  test('NotificationPrefs round trips through the wire map', () {
    final prefs = NotificationPrefs.defaults
        .withChannel(NotificationCategory.chat, push: false)
        .withChannel(NotificationCategory.promo, push: true, inApp: true)
        .withQuiet(enabled: false, from: '21:15', to: '06:45')
        .withReminders(h24: false, h2: true);
    final json = notificationPrefsToJson(prefs);

    expect((json['channels'] as Map).keys.toSet(), {
      for (final c in NotificationCategory.values) c.name,
    });
    expect(json['quietHours'], {
      'enabled': false,
      'from': '21:15',
      'to': '06:45',
    });
    expect(json['reminders'], {'h24': false, 'h2': true});
    expect(notificationPrefsFromJson(json), prefs);
  });

  test('prefs that are not an object are malformed', () {
    expect(() => notificationPrefsFromJson('x'), throwsA(isA<ApiException>()));
  });
}
