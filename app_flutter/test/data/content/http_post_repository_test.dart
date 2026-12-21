// test/data/content/http_post_repository_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/http_post_engagement_repository.dart';
import 'package:photobooking/data/content/http_post_publisher.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/http/api_client.dart';

import '../http/mock_api.dart';

Map<String, Object?> wirePost(
  String id, {
  String createdAt = '2026-12-01T03:00:00.000Z',
  Map<String, Object?> over = const {},
}) => {
  'id': id,
  'kind': 'work',
  'authorId': 'p1',
  'photographerId': 'p1',
  'serviceId': 'svc1',
  'images': [
    {'url': 'https://cdn.test/$id.jpg', 'width': 1200, 'height': 800},
  ],
  'caption': 'Chiều #chandung',
  'hashtags': ['chandung'],
  'inPortfolio': true,
  'likeCount': 2,
  'saveCount': 1,
  'createdAt': createdAt,
  ...over,
};

void main() {
  group('HttpPostRepository', () {
    test(
      'feed sends kind, specialty and limit and maps next to the cursor',
      () async {
        final api = MockApi({
          'GET /v1/posts': (r) => (
            200,
            {
              'items': [
                wirePost(
                  'a',
                  over: {
                    'specialtyId': 'portrait',
                    'albumId': 'alb',
                    'albumPosition': 2,
                  },
                ),
              ],
              'next': 'CUR1',
            },
          ),
        });
        final page = await HttpPostRepository(api.api())
            .feed(kind: PostKind.work, specialtyId: 'portrait', limit: 20);
        final q = api.requests.single.url.queryParameters;
        expect(q, {'kind': 'work', 'specialtyId': 'portrait', 'limit': '20'});
        expect(page.nextCursor, 'CUR1');
        final p = page.posts.single;
        expect(p.id, 'a');
        expect(p.kind, PostKind.work);
        expect(p.images.single.url, 'https://cdn.test/a.jpg');
        expect(p.images.single.width, 1200);
        expect(p.specialtyId, 'portrait');
        expect(p.albumId, 'alb');
        expect(p.albumPosition, 2);
        expect(p.likeCount, 2);
        expect(p.createdAt, DateTime.utc(2026, 12, 1, 3));
      },
    );

    test('the cursor goes out as after; limit is clamped; a rejected cursor is an empty last page', () async {
      final api = MockApi({
        'GET /v1/posts': (r) => r.url.queryParameters['after'] == 'bad'
            ? (400, apiError('invalid_argument'))
            : (200, {'items': <Object>[], 'next': null}),
      });
      final repo = HttpPostRepository(api.api());
      await repo.feed(cursor: 'CUR1', limit: 500);
      expect(api.requests.last.url.queryParameters, {
        'after': 'CUR1',
        'limit': '$kMaxPageSize',
      });
      final empty = await repo.feed(cursor: 'bad');
      expect(empty.posts, isEmpty);
      expect(empty.nextCursor, isNull);
    });

    test('byIds splits 120 ids into requests of 50 and drops what the server leaves out', () async {
      final api = MockApi({
        'GET /v1/posts': (r) {
          final ids = r.url.queryParameters['ids']!.split(',');
          return (
            200,
            {
              'items': [
                for (final id in ids.where((i) => i != 'x7')) wirePost(id),
              ],
              'next': null,
            },
          );
        },
      });
      final ids = [for (var i = 0; i < 120; i++) 'x$i'];
      final got = await HttpPostRepository(api.api()).byIds(ids);
      expect(
        api.requests.map(
          (r) => r.url.queryParameters['ids']!.split(',').length,
        ),
        [50, 50, 20],
      );
      expect(got.length, 119);
      expect(got.containsKey('x7'), isFalse);
    });

    test(
      'byId: a 404 is null; an id that cannot name a post makes no call',
      () async {
        final api = MockApi({'GET /v1/posts/a': (r) => (200, wirePost('a'))});
        final repo = HttpPostRepository(api.api());
        expect((await repo.byId('a'))?.id, 'a');
        expect(await repo.byId('ghost'), isNull);
        expect(await repo.byId('a/b'), isNull);
        expect(await repo.byId(''), isNull);
        expect(api.calls, ['GET /v1/posts/a', 'GET /v1/posts/ghost']);
      },
    );

    test(
      'byPhotographer, byAuthor, countByAuthor and byAlbum hit their paths',
      () async {
        (int, Object?) page(int n) => (
          200,
          {
            'items': [for (var i = 0; i < n; i++) wirePost('p$i')],
            'next': null,
          },
        );
        final api = MockApi({
          'GET /v1/photographers/p1/posts': (r) => page(2),
          'GET /v1/users/u1/posts': (r) => page(1),
          'GET /v1/users/u1/posts/count': (r) => (200, {'count': 7}),
          'GET /v1/albums/alb/posts': (r) => page(3),
        });
        final repo = HttpPostRepository(api.api());
        expect((await repo.byPhotographer('p1')).posts, hasLength(2));
        expect(
          (await repo.byAuthor('u1', kind: PostKind.realShoot)).posts,
          hasLength(1),
        );
        expect(api.requests.last.url.queryParameters['kind'], 'real_shoot');
        expect(await repo.countByAuthor('u1', kind: PostKind.work), 7);
        expect(api.requests.last.url.queryParameters, {'kind': 'work'});
        expect((await repo.byAlbum('alb', limit: 24)).posts, hasLength(3));
        expect((await repo.byAlbum('gone')).posts, isEmpty);
        expect(await repo.countByAuthor('a/b'), 0);
      },
    );
  });

  group('HttpPostEngagementRepository', () {
    test(
      'markers go through PUT and DELETE; reads use the caller\'s engagement',
      () async {
        final api = MockApi({
          'PUT /v1/posts/a/like': (r) => (204, null),
          'DELETE /v1/posts/a/like': (r) => (204, null),
          'PUT /v1/posts/a/save': (r) => (204, null),
          'DELETE /v1/posts/a/save': (r) => (204, null),
          'GET /v1/me/engagement': (r) {
            final ids = r.url.queryParameters['postIds']!.split(',');
            return (
              200,
              {
                'liked': ids.where((i) => i == 'a').toList(),
                'saved': ids.where((i) => i.startsWith('s')).toList(),
              },
            );
          },
          'GET /v1/photographers/p1/follow': (r) => (200, {'following': true}),
          'PUT /v1/photographers/p1/follow': (r) => (204, null),
          'DELETE /v1/photographers/p1/follow': (r) => (204, null),
        });
        final repo = HttpPostEngagementRepository(api.api());
        await repo.setLiked('u1', 'a', true);
        await repo.setLiked('u1', 'a', false);
        await repo.setSaved('u1', 'a', true);
        await repo.setSaved('u1', 'a', false);
        final e = await repo.engagementFor('u1', 'a');
        expect(e.liked, isTrue);
        expect(e.saved, isFalse);
        final saved = await repo.savedAmong('u1', [
          for (var i = 0; i < 60; i++) i.isEven ? 's$i' : 'x$i',
        ]);
        expect(saved.length, 30);
        expect(await repo.isFollowing('u1', 'p1'), isTrue);
        await repo.setFollowing('u1', 'p1', true);
        await repo.setFollowing('u1', 'p1', false);
        expect(api.calls.take(4), [
          'PUT /v1/posts/a/like',
          'DELETE /v1/posts/a/like',
          'PUT /v1/posts/a/save',
          'DELETE /v1/posts/a/save',
        ]);
        expect(
          api.calls.where((c) => c == 'GET /v1/me/engagement'),
          hasLength(3),
        );
        expect(await repo.savedAmong('u1', const []), isEmpty);
      },
    );
  });

  group('HttpPostPublisher', () {
    PostDraft draft({List<PostImage>? images}) => PostDraft(
      id: '01JDRAFT',
      photographerId: 'p1',
      serviceId: 'svc1',
      specialtyId: 'portrait',
      images:
          images ??
          const [
            PostImage(
              url: 'https://cdn.test/f1.jpg',
              fileId: 'f1',
              width: 1200,
              height: 800,
            ),
            PostImage(url: 'https://cdn.test/f2.jpg', fileId: 'f2'),
          ],
      caption: 'Chiều #chandung',
      albumId: 'alb',
      spotId: 'spot1',
    );

    test('posts the file ids with the draft id as Idempotency-Key and returns the server post', () async {
      final api = MockApi({
        'POST /v1/posts': (r) => (
          201,
          wirePost('01JDRAFT', over: {'albumId': 'alb', 'albumPosition': 1}),
        ),
      });
      final post = await HttpPostPublisher(api.api()).publish(draft());
      final req = api.requests.single;
      expect(req.headers['idempotency-key'], '01JDRAFT');
      expect(jsonDecode(req.body), {
        'id': '01JDRAFT',
        'serviceId': 'svc1',
        'imageFileIds': ['f1', 'f2'],
        'caption': 'Chiều #chandung',
        'specialtyId': 'portrait',
        'inPortfolio': true,
        'albumId': 'alb',
        'spotId': 'spot1',
      });
      expect(post.id, '01JDRAFT');
      expect(post.albumPosition, 1);
    });

    test('a retry after a network error reuses the same key; server codes surface as ApiException', () async {
      var calls = 0;
      final api = MockApi({
        'POST /v1/posts': (r) {
          calls++;
          if (calls == 1) return (422, apiError('not_ready'));
          return (200, wirePost('01JDRAFT'));
        },
      });
      final publisher = HttpPostPublisher(api.api());
      await expectLater(
        publisher.publish(draft()),
        throwsA(isA<ApiException>().having((e) => e.code, 'code', 'not_ready')),
      );
      expect((await publisher.publish(draft())).id, '01JDRAFT');
      expect(api.requests.map((r) => r.headers['idempotency-key']).toSet(), {
        '01JDRAFT',
      });
    });

    test('contact_leak becomes PostPublishError with its field and does not look for a landed post (be#153)', () async {
      final api = MockApi({
        'POST /v1/posts': (r) => (
          422,
          {
            ...apiError('contact_leak'),
            'details': {'field': 'caption'},
          },
        ),
        'GET /v1/posts/01JDRAFT': (r) => (200, wirePost('01JDRAFT')),
      });
      await expectLater(
        HttpPostPublisher(api.api()).publish(draft()),
        throwsA(
          isA<PostPublishError>()
              .having((e) => e.code, 'code', 'contact_leak')
              .having((e) => e.field, 'field', 'caption'),
        ),
      );
      expect(api.requests.map((r) => r.method), ['POST']);
    });

    test(
      'an image uploaded without a file id cannot be published over HTTP',
      () async {
        final api = MockApi();
        await expectLater(
          HttpPostPublisher(api.api()).publish(
            draft(images: const [PostImage(url: 'https://cdn.test/x.jpg')]),
          ),
          throwsStateError,
        );
        expect(api.requests, isEmpty);
      },
    );
  });
}
