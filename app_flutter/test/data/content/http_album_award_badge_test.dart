// test/data/content/http_album_award_badge_test.dart
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/album/album.dart';
import 'package:photobooking/data/album/http_album_repository.dart';
import 'package:photobooking/data/award/award.dart';
import 'package:photobooking/data/award/http_award_repository.dart';
import 'package:photobooking/data/badges/http_badge_repository.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/http/realtime_channel.dart';

import '../http/mock_api.dart';

Map<String, Object?> wireAlbum(
  String id, {
  int position = 1,
  int posts = 1,
  Map<String, Object?>? cover,
}) => {
  'id': id,
  'photographerId': 'p1',
  'title': 'Album $id',
  'description': '',
  'position': position,
  'postCount': posts,
  'mediaCount': posts * 2,
  'visible': posts > 0,
  'cover': ?cover,
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

Map<String, Object?> wireAward(
  String id, {
  String status = 'approved',
  Map<String, Object?>? proof,
}) => {
  'id': id,
  'photographerId': 'p1',
  'competition': 'Vietnam Photo Awards',
  'year': 2025,
  'result': 'gold',
  'status': status,
  'proof': ?proof,
  'createdAt': '2026-12-01T00:00:00.000Z',
  'updatedAt': '2026-12-01T00:00:00.000Z',
};

Future<void> settle([int ms = 450]) =>
    Future<void>.delayed(Duration(milliseconds: ms));

void main() {
  late FakeRealtimeChannel channel;
  setUp(() {
    channel = FakeRealtimeChannel();
    RealtimeChannelHolder.current = channel;
  });
  tearDown(() => RealtimeChannelHolder.current = null);

  group('HttpAlbumRepository', () {
    test(
      'watchAlbums emits, then refetches once for a burst of change events',
      () async {
        var round = 0;
        final api = MockApi({
          'GET /v1/photographers/p1/albums': (r) {
            round++;
            return (
              200,
              {
                'items': [
                  wireAlbum(
                    'a1',
                    cover: {
                      'postId': 'q1',
                      'imageIndex': 0,
                      'url': 'https://cdn.test/q1.jpg',
                    },
                  ),
                  if (round > 1) wireAlbum('a2', position: 2, posts: 0),
                ],
              },
            );
          },
        });
        final got = <List<AlbumSummary>>[];
        final sub = HttpAlbumRepository(api.api())
            .watchAlbums('p1', includeEmpty: true)
            .listen(got.add);
        await settle(50);
        expect(api.requests.single.url.queryParameters, {
          'includeEmpty': 'true',
        });
        expect(got.single.single.coverUrl, 'https://cdn.test/q1.jpg');
        for (var i = 0; i < 3; i++) {
          channel.emit(
            const ChangeEvent(topic: 'photographer:p1:albums', kind: 'changed'),
          );
        }
        await settle();
        expect(round, 2);
        expect(got.last.map((a) => a.id), ['a1', 'a2']);
        await sub.cancel();
      },
    );

    test(
      'an album without a cover takes the first image of its first post',
      () async {
        final api = MockApi({
          'GET /v1/photographers/p1/albums': (r) => (
            200,
            {
              'items': [
                wireAlbum('a1', posts: 2),
                wireAlbum('empty', posts: 0),
              ],
            },
          ),
          'GET /v1/albums/a1/posts': (r) => (
            200,
            {
              'items': [
                {
                  'id': 'q1',
                  'kind': 'work',
                  'authorId': 'p1',
                  'photographerId': 'p1',
                  'serviceId': 's',
                  'images': [
                    {
                      'url': 'https://cdn.test/first.jpg',
                      'width': 1,
                      'height': 1,
                    },
                  ],
                  'caption': '',
                  'hashtags': <String>[],
                  'inPortfolio': true,
                  'likeCount': 0,
                  'saveCount': 0,
                  'createdAt': '2026-12-01T00:00:00.000Z',
                },
              ],
              'next': null,
            },
          ),
        });
        final list = await HttpAlbumRepository(api.api())
            .watchAlbums('p1', includeEmpty: false)
            .first;
        expect(list.map((a) => a.coverUrl), [
          'https://cdn.test/first.jpg',
          null,
        ]);
        expect(
          api.requests
              .where((r) => r.url.path == '/v1/albums/a1/posts')
              .single
              .url
              .queryParameters['limit'],
          '1',
        );
      },
    );

    test('writes hit the contract paths; create sends an Idempotency-Key; errors map to AlbumError', () async {
      final api = MockApi({
        'POST /v1/albums': (r) => jsonDecode(r.body)['title'] == 'Trùng'
            ? (409, apiError('conflict'))
            : (201, wireAlbum('new1')),
        'PATCH /v1/albums/a1': (r) => (204, null),
        'DELETE /v1/albums/a1': (r) => (204, null),
        'POST /v1/albums/reorder': (r) => (204, null),
        'POST /v1/albums/move-posts': (r) => (204, null),
        'POST /v1/albums/a1/reorder-posts': (r) => (204, null),
        'GET /v1/albums/a1': (r) => (200, wireAlbum('a1')),
      });
      final repo = HttpAlbumRepository(api.api());
      expect(await repo.create(title: 'Cưới', description: 'Ảnh'), 'new1');
      expect(api.requests.last.headers['idempotency-key'], isNotEmpty);
      await expectLater(
        repo.create(title: 'Trùng'),
        throwsA(isA<AlbumError>().having((e) => e.code, 'code', 'conflict')),
      );
      await repo.update(
        'a1',
        title: 'Mới',
        cover: const AlbumCoverPick('q1', 1),
      );
      expect(jsonDecode(api.requests.last.body), {
        'title': 'Mới',
        'cover': {'postId': 'q1', 'imageIndex': 1},
      });
      await repo.update('a1', cover: const AlbumCoverAuto());
      expect(jsonDecode(api.requests.last.body), {'cover': null});
      await repo.reorder(['a2', 'a1']);
      expect(jsonDecode(api.requests.last.body), {
        'albumIds': ['a2', 'a1'],
      });
      await repo.movePosts(null, ['q1']);
      expect(jsonDecode(api.requests.last.body), {
        'albumId': null,
        'postIds': ['q1'],
      });
      await repo.reorderPosts('a1', ['q2', 'q1']);
      await repo.delete('a1');
      expect((await repo.album('a1'))?.id, 'a1');
      expect(await repo.album('ghost'), isNull);
      await expectLater(
        repo.delete('ghost'),
        throwsA(isA<AlbumError>().having((e) => e.code, 'code', 'not_found')),
      );
    });
  });

  group('HttpAlbumRepository contact_leak (be#153)', () {
    Map<String, Object?> leak(String field) => {
      ...apiError('contact_leak'),
      'details': {'field': field},
    };

    test('create and update carry the refused field on AlbumError', () async {
      final api = MockApi({
        'POST /v1/albums': (r) => (422, leak('description')),
        'PATCH /v1/albums/a1': (r) => (422, leak('title')),
      });
      final repo = HttpAlbumRepository(api.api());
      await expectLater(
        repo.create(title: 'Cưới', description: 'gọi 0901234567'),
        throwsA(
          isA<AlbumError>()
              .having((e) => e.code, 'code', 'contact_leak')
              .having((e) => e.field, 'field', 'description'),
        ),
      );
      await expectLater(
        repo.update('a1', title: 'zalo 0901234567'),
        throwsA(
          isA<AlbumError>()
              .having((e) => e.code, 'code', 'contact_leak')
              .having((e) => e.field, 'field', 'title'),
        ),
      );
    });
  });

  group('HttpAwardRepository', () {
    test(
      'watchMine reads /v1/me/awards and refreshes on user:<uid>:awards',
      () async {
        var round = 0;
        final api = MockApi({
          'GET /v1/me/awards': (r) {
            round++;
            return (
              200,
              {
                'items': [
                  wireAward('aw1', status: round == 1 ? 'pending' : 'approved'),
                ],
              },
            );
          },
        });
        final got = <List<Award>>[];
        final sub = HttpAwardRepository(api.api())
            .watchMine('p1')
            .listen(got.add);
        await settle(50);
        expect(got.single.single.status, AwardStatus.pending);
        channel.emit(
          const ChangeEvent(topic: 'user:p1:awards', kind: 'changed'),
        );
        await settle();
        expect(got.last.single.status, AwardStatus.approved);
        await sub.cancel();
      },
    );

    test('watchApproved and watchTier read the photographer list', () async {
      final api = MockApi({
        'GET /v1/photographers/p1/awards': (r) => (
          200,
          {
            'items': [wireAward('aw1')],
            'tier': {
              'providerType': 'artist',
              'artistSince': '2026-11-01T00:00:00.000Z',
              'approvedAwardCount': 3,
              'verified': true,
            },
          },
        ),
      });
      final repo = HttpAwardRepository(api.api());
      expect((await repo.watchApproved('p1').first).single.id, 'aw1');
      final tier = await repo.watchTier('p1').first;
      expect(
        tier,
        AwardTier(
          providerType: ProviderType.artist,
          approvedCount: 3,
          artistSince: DateTime.utc(2026, 11),
          verified: true,
        ),
      );
      expect(await repo.watchTier('ghost').first, isNull);
    });

    test('create and update send proof file ids; loadDraft needs the owner\'s proof', () async {
      final api = MockApi({
        'POST /v1/awards': (r) => (
          201,
          wireAward(
            'aw9',
            status: 'pending',
            proof: {
              'links': <String>[],
              'fileIds': ['f1'],
              'urls': ['u'],
            },
          ),
        ),
        'PATCH /v1/awards/aw9': (r) => (204, null),
        'DELETE /v1/awards/aw9': (r) => (204, null),
        'GET /v1/awards/aw9': (r) => (
          200,
          wireAward(
            'aw9',
            status: 'pending',
            proof: {
              'links': ['https://a.vn'],
              'fileIds': ['f1'],
              'urls': ['u'],
            },
          ),
        ),
        'GET /v1/awards/theirs': (r) => (200, wireAward('theirs')),
      });
      final repo = HttpAwardRepository(api.api());
      const draft = AwardDraft(
        awardId: 'aw9',
        competition: 'VPA',
        year: 2025,
        result: AwardResult.gold,
        proofPaths: ['f1'],
        proofLinks: ['https://a.vn'],
      );
      await repo.create(draft);
      expect(api.requests.last.headers['idempotency-key'], 'aw9');
      expect(jsonDecode(api.requests.last.body), {
        'id': 'aw9',
        'competition': 'VPA',
        'year': 2025,
        'category': null,
        'result': 'gold',
        'workPostId': null,
        'proofFiles': ['f1'],
        'proofLinks': ['https://a.vn'],
      });
      await repo.update(draft);
      expect(
        (jsonDecode(api.requests.last.body) as Map).containsKey('id'),
        isFalse,
      );
      final loaded = await repo.loadDraft('aw9');
      expect(loaded?.proofPaths, ['f1']);
      expect(loaded?.proofLinks, ['https://a.vn']);
      expect(loaded?.result, AwardResult.gold);
      expect(await repo.loadDraft('theirs'), isNull);
      expect(await repo.loadDraft('ghost'), isNull);
      await repo.delete('aw9');
      await expectLater(repo.delete('ghost'), throwsA(isA<AwardError>()));
    });
  });

  group('HttpBadgeRepository', () {
    test(
      'catalog once; earned and progress refresh on user:<uid>:badges',
      () async {
        var round = 0;
        final api = MockApi({
          'GET /v1/badges': (r) => (
            200,
            {
              'items': [
                {
                  'id': 'b2',
                  'name': 'Hai',
                  'shortName': null,
                  'description': 'd',
                  'icon': 'star',
                  'source': 'system',
                  'audience': 'both',
                  'order': 20,
                  'progress': 'none',
                  'revocable': false,
                  'hiddenWhenLocked': false,
                },
                {
                  'id': 'b1',
                  'name': 'Một',
                  'shortName': 'M',
                  'description': 'd',
                  'icon': 'bolt',
                  'source': 'review',
                  'audience': 'photographer',
                  'order': 10,
                  'progress': 'metric',
                  'revocable': true,
                  'hiddenWhenLocked': true,
                },
              ],
            },
          ),
          'GET /v1/users/u1/badges': (r) {
            round++;
            return (
              200,
              {
                'items': [
                  {
                    'badgeId': 'b1',
                    'awardedAt': '2026-12-01T00:00:00.000Z',
                    'snapshotText': 'mốc',
                  },
                  if (round > 1)
                    {
                      'badgeId': 'b2',
                      'awardedAt': '2026-12-02T00:00:00.000Z',
                      'snapshotText': '',
                    },
                ],
              },
            );
          },
          'GET /v1/me/badge-progress': (r) => (
            200,
            {
              'b2': {'current': 1, 'target': 3},
            },
          ),
        });
        final repo = HttpBadgeRepository(api.api());
        final cat = await repo.catalog();
        expect(cat.map((b) => b.id), ['b1', 'b2']);
        expect(cat.first.hasProgress, isTrue);
        expect(cat.first.label, 'M');
        final earned = <int>[];
        final sub = repo.watchEarned('u1').listen((l) => earned.add(l.length));
        final progress = await repo.watchProgress('u1').first;
        expect(progress['b2']?.target, 3);
        await settle(50);
        channel.emit(
          const ChangeEvent(topic: 'user:u1:badges', kind: 'changed'),
        );
        await settle();
        expect(earned, [1, 2]);
        await sub.cancel();
      },
    );
  });
}
