// test/data/contracts/notification_contract.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/notifications/app_notification.dart';
import 'package:photobooking/data/notifications/notification_prefs.dart';
import 'package:photobooking/data/notifications/notification_prefs_repository.dart';
import 'package:photobooking/data/notifications/notification_repository.dart';

/// What the seeded contract world gives `ctr_customer` (#58): four inbox
/// rows, two unread, among them the grouped chat rows `g_chat_<chatId>`
/// (type `chat_message`, tab `system`, category `chat`).
const worldInboxRows = 4;
const worldInboxUnread = 2;

class NotificationHarness {
  const NotificationHarness({required this.notifications, required this.prefs});
  final NotificationRepository notifications;
  final NotificationPrefsRepository prefs;
}

/// [create] builds the repositories acting as [uid]. Run against a freshly
/// seeded world: the `markAllRead` case leaves the customer with 0 unread.
void notificationRepositoryContract(
  String label,
  Future<NotificationHarness> Function(String uid) create, {
  required String uid,
  required List<String> chatIds,
}) {
  group('$label NotificationRepository contract', () {
    test(
      'the first page has the world rows, with the grouped chat rows',
      () async {
        final h = await create(uid);
        final page = await h.notifications.watchFirstPage(uid).first;
        expect(page.items.length, worldInboxRows);
        expect(page.items.where((n) => n.unread).length, worldInboxUnread);
        for (var i = 1; i < page.items.length; i++) {
          expect(
            page.items[i - 1].createdAt.isBefore(page.items[i].createdAt),
            isFalse,
            reason: 'newest first',
          );
        }
        for (final chatId in chatIds) {
          final row = page.items.where((n) => n.id == 'g_chat_$chatId');
          if (row.isEmpty) continue;
          expect(row.single.category, NotificationCategory.chat);
          expect(row.single.tab, NotificationTab.system);
          expect(row.single.type, 'chat_message');
        }
      },
    );

    test('the unread count matches the unread rows', () async {
      final h = await create(uid);
      expect(
        await h.notifications.watchUnreadCount(uid).first,
        worldInboxUnread,
      );
    });

    test('a tab filter keeps only that tab', () async {
      final h = await create(uid);
      final page = await h.notifications
          .watchFirstPage(uid, tab: NotificationTab.system)
          .first;
      expect(page.items.every((n) => n.tab == NotificationTab.system), isTrue);
    });

    test('targetExists is true for a target of another kind', () async {
      final h = await create(uid);
      expect(await h.notifications.targetExists('/profile'), isTrue);
    });

    test('markAllRead leaves 0 unread', () async {
      final h = await create(uid);
      await h.notifications.markAllRead();
      final page = await h.notifications.watchFirstPage(uid).first;
      expect(page.items.where((n) => n.unread), isEmpty);
    });
  });

  group('$label NotificationPrefs contract', () {
    test('prefs round trip', () async {
      final h = await create(uid);
      final changed = NotificationPrefs.defaults
          .withChannel(NotificationCategory.chat, push: false)
          .withQuiet(enabled: true, from: '23:00', to: '06:30')
          .withReminders(h24: false);
      try {
        await h.prefs.save(uid, changed);
        final back = (await h.prefs.watch(uid).first).prefs;
        expect(back, changed);
      } finally {
        await h.prefs.save(uid, NotificationPrefs.defaults);
      }
    });
  });
}
