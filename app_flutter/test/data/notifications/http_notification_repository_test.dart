import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/notifications/app_notification.dart';
import 'package:photobooking/data/notifications/http_notification_repository.dart';

import '../http/mock_api.dart';

Map<String, Object?> _row(
  String id,
  int minute, {
  String tab = 'activity',
  String? readAt,
}) => {
  'id': id,
  'type': 'booking_accepted',
  'tab': tab,
  'category': 'booking',
  'title': 'Tiêu đề $id',
  'body': 'b',
  'target': '/b/b1',
  'createdAt': DateTime.utc(2026, 11, 20, 8, minute).toIso8601String(),
  'readAt': readAt,
  'actors': <Object?>[],
  'count': 1,
  'thumbUrl': null,
};

void main() {
  late FakeRealtimeChannel channel;
  setUp(() => channel = FakeRealtimeChannel());

  HttpNotificationRepository make(MockApi mock) =>
      HttpNotificationRepository(mock.api(), channel: channel);

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 450));

  test(
    'first page with a tab filter sends tab=activity and the limit',
    () async {
      final mock = MockApi({
        'GET /v1/notifications': (_) => (
          200,
          {
            'items': [_row('n2', 2), _row('n1', 1)],
            'next': null,
          },
        ),
      });
      final page = await make(mock)
          .watchFirstPage('u1', tab: NotificationTab.activity, limit: 10)
          .first;
      expect(page.items.map((n) => n.id), ['n2', 'n1']);
      expect(page.next, isNull);
      final q = mock.requests.single.url.queryParameters;
      expect(q['tab'], 'activity');
      expect(q['limit'], '10');
    },
  );

  test('no tab sends no tab parameter', () async {
    final mock = MockApi({
      'GET /v1/notifications': (_) =>
          (200, {'items': <Object?>[], 'next': null}),
    });
    await make(mock).watchFirstPage('u1').first;
    expect(
      mock.requests.single.url.queryParameters.containsKey('tab'),
      isFalse,
    );
  });

  test(
    'page continues with the server cursor of the cursor it is given',
    () async {
      final mock = MockApi({
        'GET /v1/notifications': (r) {
          final after = r.url.queryParameters['after'];
          if (after == null) {
            return (
              200,
              {
                'items': [_row('n3', 3), _row('n2', 2)],
                'next': '1000:n2',
              },
            );
          }
          expect(after, '1000:n2');
          return (
            200,
            {
              'items': [_row('n1', 1)],
              'next': null,
            },
          );
        },
      });
      final repo = make(mock);
      final first = await repo.watchFirstPage('u1', limit: 2).first;
      expect(first.next, isNotNull);
      expect(first.next!.id, 'n2');
      final second = await repo.page('u1', after: first.next!, limit: 2);
      expect(second.items.map((n) => n.id), ['n1']);
      expect(second.next, isNull);
    },
  );

  test('a cursor the server never handed out gives an empty page', () async {
    final mock = MockApi();
    final page = await make(mock).page(
      'u1',
      after: NotificationCursor(createdAt: DateTime.utc(2026), id: 'zz'),
    );
    expect(page.items, isEmpty);
    expect(page.next, isNull);
    expect(mock.requests, isEmpty);
  });

  test('an event on user:<uid>:notifications refetches page 1 and the unread count', () async {
    var rows = 1;
    var unread = 1;
    final mock = MockApi({
      'GET /v1/notifications': (_) => (
        200,
        {
          'items': [for (var i = rows; i >= 1; i--) _row('n$i', i)],
          'next': null,
        },
      ),
      'GET /v1/notifications/unread-count': (_) => (200, {'count': unread}),
    });
    final repo = make(mock);
    final pages = <int>[];
    final counts = <int>[];
    final a = repo
        .watchFirstPage('u1')
        .listen((p) => pages.add(p.items.length));
    final b = repo.watchUnreadCount('u1').listen(counts.add);
    await settle();
    expect(pages, [1]);
    expect(counts, [1]);

    rows = 2;
    unread = 2;
    channel.emit(
      const ChangeEvent(topic: 'user:u1:notifications', kind: 'changed'),
    );
    await settle();
    expect(pages, [1, 2]);
    expect(counts, [1, 2]);
    await a.cancel();
    await b.cancel();
  });

  test('latest asks for one row', () async {
    final mock = MockApi({
      'GET /v1/notifications': (_) => (
        200,
        {
          'items': [_row('n9', 9)],
          'next': null,
        },
      ),
    });
    final n = await make(mock).latest('u1');
    expect(n!.id, 'n9');
    expect(mock.requests.single.url.queryParameters['limit'], '1');

    final none = await make(
      MockApi({
        'GET /v1/notifications': (_) =>
            (200, {'items': <Object?>[], 'next': null}),
      }),
    ).latest('u1');
    expect(none, isNull);
  });

  test('markRead with 150 ids makes two POSTs of at most 100', () async {
    final mock = MockApi({
      'POST /v1/notifications/read': (r) =>
          (200, {'marked': (jsonDecode(r.body)['ids'] as List).length}),
    });
    await make(mock).markRead('u1', [for (var i = 0; i < 150; i++) 'n$i']);
    expect(mock.calls, [
      'POST /v1/notifications/read',
      'POST /v1/notifications/read',
    ]);
    final sizes = [
      for (final r in mock.requests) (jsonDecode(r.body)['ids'] as List).length,
    ];
    expect(sizes, [100, 50]);
  });

  test('markRead with no ids calls nothing', () async {
    final mock = MockApi();
    await make(mock).markRead('u1', const []);
    expect(mock.requests, isEmpty);
  });

  test('markAllRead then watchUnreadCount emits 0', () async {
    var unread = 3;
    final mock = MockApi({
      'GET /v1/notifications/unread-count': (_) => (200, {'count': unread}),
      'POST /v1/notifications/read-all': (_) {
        final marked = unread;
        unread = 0;
        return (200, {'marked': marked});
      },
    });
    final repo = make(mock);
    final counts = <int>[];
    final sub = repo.watchUnreadCount('u1').listen(counts.add);
    await settle();
    expect(counts, [3]);

    await repo.markAllRead();
    channel.emit(
      const ChangeEvent(topic: 'user:u1:notifications', kind: 'changed'),
    );
    await settle();
    expect(counts, [3, 0]);
    await sub.cancel();
  });

  test(
    'targetExists maps {exists:false} to false and passes the target',
    () async {
      final mock = MockApi({
        'GET /v1/notifications/target-exists': (r) =>
            (200, {'exists': r.url.queryParameters['target'] != '/b/gone'}),
      });
      final repo = make(mock);
      expect(await repo.targetExists('/b/gone'), isFalse);
      expect(await repo.targetExists('/chat/c1'), isTrue);
      expect(mock.requests.first.url.queryParameters['target'], '/b/gone');
    },
  );
}
