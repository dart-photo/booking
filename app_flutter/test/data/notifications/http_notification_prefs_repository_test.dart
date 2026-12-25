import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/notifications/app_notification.dart';
import 'package:photobooking/data/notifications/http_notification_prefs_repository.dart';
import 'package:photobooking/data/notifications/notification_prefs.dart';

import '../http/mock_api.dart';

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test('watch emits the server prefs and never reports the cache', () async {
    final mock = MockApi({
      'GET /v1/me/notification-prefs': (_) =>
          (200, NotificationPrefs.defaults.toMap()),
    });
    final snap = await HttpNotificationPrefsRepository(
      mock.api(),
      channel: channel,
    ).watch('u1').first;
    expect(snap.prefs, NotificationPrefs.defaults);
    expect(snap.fromCache, isFalse);
  });

  test('prefs save then watch emits the saved value', () async {
    var stored = NotificationPrefs.defaults.toMap();
    final mock = MockApi({
      'GET /v1/me/notification-prefs': (_) => (200, stored),
      'PUT /v1/me/notification-prefs': (r) {
        stored = (jsonDecode(r.body) as Map).cast<String, Object?>();
        return (200, stored);
      },
    });
    final repo = HttpNotificationPrefsRepository(mock.api(), channel: channel);
    final seen = <NotificationPrefs>[];
    final sub = repo.watch('u1').listen((s) => seen.add(s.prefs));
    await settle();
    expect(seen, [NotificationPrefs.defaults]);

    final next = NotificationPrefs.defaults
        .withChannel(NotificationCategory.chat, push: false)
        .withQuiet(enabled: false);
    await repo.save('u1', next);
    channel.emit(
      const ChangeEvent(topic: 'user:u1:notification_prefs', kind: 'changed'),
    );
    await settle();
    expect(seen.last, next);
    final put = mock.requests.firstWhere((r) => r.method == 'PUT');
    expect(jsonDecode(put.body), next.toMap());
    await sub.cancel();
  });

  test('the realtime topic is user:<uid>:notification_prefs', () async {
    final mock = MockApi({
      'GET /v1/me/notification-prefs': (_) =>
          (200, NotificationPrefs.defaults.toMap()),
    });
    final sub = HttpNotificationPrefsRepository(
      mock.api(),
      channel: channel,
    ).watch('u1').listen((_) {});
    await settle();
    expect(channel.listenersFor('user:u1:notification_prefs'), 1);
    await sub.cancel();
  });

  test('a 400 on save surfaces as the ApiException', () async {
    final mock = MockApi({
      'PUT /v1/me/notification-prefs': (_) =>
          (400, apiError('invalid_argument')),
    });
    await expectLater(
      HttpNotificationPrefsRepository(
        mock.api(),
        channel: channel,
      ).save('u1', NotificationPrefs.defaults),
      throwsA(
        isA<ApiException>()
            .having((e) => e.status, 'status', 400)
            .having((e) => e.code, 'code', 'invalid_argument'),
      ),
    );
  });
}
