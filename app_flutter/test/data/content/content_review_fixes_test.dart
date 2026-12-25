// test/data/content/content_review_fixes_test.dart
//
// The be#52 final review: each test reproduces one finding.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/album/album_providers.dart';
import 'package:photobooking/data/album/http_album_repository.dart';
import 'package:photobooking/data/award/award_providers.dart';
import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/badges/badge_providers.dart';
import 'package:photobooking/data/content/cached_photographer_repository.dart';
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/http_post_publisher.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/content/http_saved_follow_repository.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/saved_follow_providers.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';

import '../http/mock_api.dart';

Map<String, Object?> wirePost(
  String id, {
  List<Object?>? images,
  String authorId = 'p1',
}) => {
  'id': id,
  'kind': 'work',
  'authorId': authorId,
  'photographerId': authorId,
  'serviceId': 's1',
  'images':
      images ??
      [
        {'url': 'https://cdn.test/$id.jpg', 'width': 1, 'height': 1},
      ],
  'caption': '',
  'hashtags': <String>[],
  'inPortfolio': true,
  'likeCount': 0,
  'saveCount': 0,
  'createdAt': '2026-12-01T00:00:00.000Z',
};

Map<String, Object?> wireAlbum(String id) => {
  'id': id,
  'photographerId': 'p1',
  'title': id,
  'description': '',
  'position': 1,
  'postCount': 2,
  'mediaCount': 2,
  'visible': true,
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

void main() {
  test('C1: content repositories get the app realtime channel (no global holder needed)', () async {
    final api = MockApi({
      'GET /v1/photographers/p1/albums': (r) => (200, {'items': <Object>[]}),
      'GET /v1/me/awards': (r) => (200, {'items': <Object>[]}),
      'GET /v1/users/p1/badges': (r) => (200, {'items': <Object>[]}),
    });
    final c = ProviderContainer(
      overrides: [
        backendConfigProvider.overrideWithValue(
          BackendConfig.parse(baseUrl: 'http://api.test'),
        ),
        apiClientProvider.overrideWithValue(api.api()),
        realtimeChannelProvider.overrideWithValue(FakeRealtimeChannel()),
      ],
    );
    addTearDown(c.dispose);
    expect(
      await c
          .read(albumRepositoryProvider)
          .watchAlbums('p1', includeEmpty: true)
          .first,
      isEmpty,
    );
    expect(
      await c.read(awardRepositoryProvider).watchMine('p1').first,
      isEmpty,
    );
    expect(
      await c.read(badgeRepositoryProvider).watchEarned('p1').first,
      isEmpty,
    );
    expect(
      c.read(savedFollowRepositoryProvider),
      isA<HttpSavedFollowRepository>(),
    );
  });

  setUp(() => RealtimeChannelHolder.current = null);

  test('I2: a post the server sends without a readable image is skipped, not the whole page', () async {
    final api = MockApi({
      'GET /v1/posts': (r) => (
        200,
        {
          'items': [
            wirePost('a'),
            wirePost('broken', images: const []),
            wirePost('b'),
          ],
          'next': null,
        },
      ),
    });
    final repo = HttpPostRepository(api.api());
    expect((await repo.feed()).posts.map((p) => p.id), ['a', 'b']);
    expect((await repo.byIds(['a', 'broken', 'b'])).keys.toSet(), {'a', 'b'});
  });

  test('I3: a retry whose body changed after a lost answer returns the stored post', () async {
    final api = MockApi({
      'POST /v1/posts': (r) => (400, apiError('invalid_argument')),
      'GET /v1/posts/d1': (r) => (200, wirePost('d1')),
    });
    const draft = PostDraft(
      id: 'd1',
      photographerId: 'p1',
      serviceId: 's1',
      images: [PostImage(url: 'https://x', fileId: 'f1')],
      caption: 'sửa sau lần lỗi',
    );
    expect((await HttpPostPublisher(api.api()).publish(draft)).id, 'd1');
    // A real refusal of a post that does not exist still surfaces.
    final refused = MockApi({
      'POST /v1/posts': (r) => (400, apiError('invalid_argument')),
    });
    await expectLater(
      HttpPostPublisher(refused.api()).publish(draft),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'invalid_argument'),
      ),
    );
    // Someone else's post with that id is not ours to return.
    final foreign = MockApi({
      'POST /v1/posts': (r) => (409, apiError('conflict')),
      'GET /v1/posts/d1': (r) => (200, wirePost('d1', authorId: 'other')),
    });
    await expectLater(
      HttpPostPublisher(foreign.api()).publish(draft),
      throwsA(isA<ApiException>()),
    );
  });

  test('I4: the candidate pool is cached per search cell', () async {
    final calls = <String?>[];
    var cell = 'w3gvk1';
    final inner = _CountingPhotographers((key) => calls.add(key));
    final cached = CachedPhotographerRepository(
      inner,
      clock: () => DateTime.utc(2026),
      poolKey: () => cell,
    );
    await cached.candidates();
    await cached.candidates();
    cell = 'w7er8u';
    await cached.candidates();
    expect(calls, hasLength(2));
  });

  test('I5: a cover lookup that fails leaves the album without a cover, and the list still loads', () async {
    final api = MockApi({
      'GET /v1/photographers/p1/albums': (r) => (
        200,
        {
          'items': [wireAlbum('a1'), wireAlbum('a2')],
        },
      ),
      'GET /v1/albums/a1/posts': (r) => (500, apiError('internal')),
      'GET /v1/albums/a2/posts': (r) => (
        200,
        {
          'items': [wirePost('q')],
          'next': null,
        },
      ),
    });
    final list = await HttpAlbumRepository(
      api.api(),
      channel: FakeRealtimeChannel(),
    ).watchAlbums('p1', includeEmpty: false).first;
    expect(list.map((a) => a.coverUrl), [null, 'https://cdn.test/q.jpg']);
  });

  group('I6: HttpSavedFollowRepository', () {
    test('saved posts, saved photographers, following, followers and counts read the API', () async {
      final api = MockApi({
        'GET /v1/me/saved-posts': (r) => (
          200,
          {
            'items': [wirePost('s1')],
            'next': 'N1',
          },
        ),
        'GET /v1/me/saved-photographers': (r) => (
          200,
          {
            'items': [
              {
                'photographerId': 'p2',
                'displayName': 'P2',
                'since': '2026-11-01T00:00:00.000Z',
              },
            ],
            'next': null,
          },
        ),
        'GET /v1/me/following': (r) => (
          200,
          {
            'items': [
              {
                'photographerId': 'p3',
                'displayName': 'P3',
                'since': '2026-11-01T00:00:00.000Z',
              },
            ],
            'next': 'F2',
          },
        ),
        'GET /v1/photographers/p1/followers': (r) => (
          200,
          {
            'items': [
              {
                'userId': 'u9',
                'displayName': 'U9',
                'avatarUrl': null,
                'since': '2026-11-02T00:00:00.000Z',
              },
            ],
            'next': null,
          },
        ),
        'GET /v1/me/following/ids': (r) => (
          200,
          {
            'ids': ['p3'],
          },
        ),
        'GET /v1/me/social-counts': (r) =>
            (200, {'following': 1, 'savedPhotographers': 1, 'savedPosts': 1}),
        'GET /v1/me/saved-photographers/p2': (r) => (200, {'saved': true}),
        'PUT /v1/me/saved-photographers/p2': (r) => (204, null),
        'DELETE /v1/me/saved-photographers/p2': (r) => (204, null),
        'GET /v1/photographers/p1': (r) =>
            (200, {'id': 'p1', 'followerCount': 4}),
      });
      final photographers = _CountingPhotographers((_) {});
      final repo = HttpSavedFollowRepository(
        api.api(),
        photographers: photographers,
      );
      final saved = await repo.savedPosts('u1', limit: 30);
      expect((saved.items.single.id, saved.cursor), ('s1', 'N1'));
      expect(api.requests.last.url.queryParameters, {'limit': '30'});
      expect((await repo.savedPhotographers('u1')).items.single.id, 'p2');
      final following = await repo.following('u1', cursor: 'F1');
      expect((following.items.single.id, following.cursor), ('p3', 'F2'));
      expect(
        api.requests
            .where((r) => r.url.path == '/v1/me/following')
            .single
            .url
            .queryParameters['after'],
        'F1',
      );
      final followers = await repo.followers('p1');
      expect(followers.items.single.userId, 'u9');
      expect(followers.items.single.since, DateTime.utc(2026, 11, 2));
      expect(await repo.followingIds('u1'), {'p3'});
      final counts = await repo.counts('u1');
      expect(
        (counts.following, counts.savedPosts, counts.savedPhotographers),
        (1, 1, 1),
      );
      expect(await repo.isPhotographerSaved('u1', 'p2'), isTrue);
      await repo.setPhotographerSaved('u1', 'p2', true);
      await repo.setPhotographerSaved('u1', 'p2', false);
      expect(await repo.followerCount('p1'), 4);
      expect(await repo.followerCount('ghost'), isNull);
    });
  });
}

/// Counts pool reads (with the key it was read for) and resolves summaries by id.
class _CountingPhotographers implements PhotographerRepository {
  _CountingPhotographers(this.onCandidates);
  final void Function(String?) onCandidates;

  @override
  Future<List<PhotographerSummary>> candidates({int limit = 200}) async {
    onCandidates(null);
    return const [];
  }

  @override
  Future<Map<String, PhotographerSummary>> summaries(
    Iterable<String> ids,
  ) async => {
    for (final id in ids) id: PhotographerSummary(id: id, displayName: id),
  };

  @override
  Future<List<PhotographerSummary>> freeThisWeek({
    required DateTime now,
    int limit = 12,
  }) async => const [];

  @override
  Future<List<PhotographerSummary>> membersOf(
    String studioId, {
    int limit = 10,
  }) async => const [];
}
