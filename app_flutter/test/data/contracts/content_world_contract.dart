// test/data/contracts/content_world_contract.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/album/album.dart';
import 'package:photobooking/data/album/album_repository.dart';
import 'package:photobooking/data/award/award.dart';
import 'package:photobooking/data/award/award_repository.dart';
import 'package:photobooking/data/badges/badge.dart';
import 'package:photobooking/data/badges/badge_repository.dart';
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/fake_content_repositories.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/saved_follow_repository.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_repository.dart';

import '../../support/fake_spot_repository.dart';
import 'contract_world.dart';

/// The `content` block of the contract world (#52): seeded in booking-be by
/// `seedContractWorld`, read here so the Fake and the HTTP adapters answer the
/// same questions about the same rows.
class ContentWorld {
  ContentWorld._(this.json);
  final Map<String, dynamic> json;

  static ContentWorld load() {
    final j = jsonDecode(
      File(contractWorldPath).readAsStringSync(),
    ) as Map<String, dynamic>;
    return ContentWorld._(j['content'] as Map<String, dynamic>);
  }

  String get photographerId => json['photographerId'] as String;
  String get serviceId => json['serviceId'] as String;
  String get albumId => (json['album'] as Map)['id'] as String;
  String get albumTitle => (json['album'] as Map)['title'] as String;
  List<Map<String, dynamic>> get posts =>
      (json['posts'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get awards =>
      (json['awards'] as List).cast<Map<String, dynamic>>();
  List<Map<String, dynamic>> get spots =>
      (json['spots'] as List).cast<Map<String, dynamic>>();

  /// Post ids newest first (the seed dates them one day apart, the last newest).
  List<String> get postIdsNewestFirst => [
    for (final p in posts.reversed) p['id'] as String,
  ];
  List<String> get albumPostIds => [
    for (final p in posts)
      if (p['inAlbum'] == true) p['id'] as String,
  ];
  String get approvedAwardId =>
      awards.firstWhere((a) => a['status'] == 'approved')['id'] as String;
  String get pinnedSpotId =>
      spots.firstWhere((s) => s['pinned'] == true)['id'] as String;
  String get hiddenSpotId =>
      spots.firstWhere((s) => s['hidden'] == true)['id'] as String;
  String get archivedSpotId =>
      spots.firstWhere((s) => s['status'] == 'archived')['id'] as String;

  /// be#63: the spots [uid] saved (`savedSpots`; the seed gives them one time).
  List<String> savedSpotIdsOf(String uid) => [
    for (final s in (json['savedSpots'] as List? ?? const []).cast<Map>())
      if (s['userId'] == uid) s['spotId'] as String,
  ];
}

typedef ContentRepos = ({
  PostRepository posts,
  PostEngagementRepository engagement,
  AlbumRepository albums,
  AwardRepository awards,
  BadgeRepository badges,
  SpotRepository spots,
  PhotographerRepository photographers,
  SavedFollowRepository saved,
  String viewer,
});

/// [as] reads as that user (default: the world customer); owner paths pass the photographer.
typedef ContentReposFactory = Future<ContentRepos> Function(
  ContentWorld world, {
  String? as,
});

void postContract(String name, ContentReposFactory make) {
  group('Post contract (world): $name', () {
    final w = ContentWorld.load();

    test(
      'the work feed lists the world posts newest first and pages by cursor',
      () async {
        final r = await make(w);
        final ids = (await r.posts.feed(
          kind: PostKind.work,
          limit: 50,
        )).posts.map((p) => p.id).where(w.postIdsNewestFirst.contains);
        expect(ids, w.postIdsNewestFirst);
        final mine = await r.posts.byPhotographer(w.photographerId, limit: 2);
        expect(mine.posts, hasLength(2));
        expect(mine.nextCursor, isNotNull);
        final rest = await r.posts.byPhotographer(
          w.photographerId,
          limit: 2,
          cursor: mine.nextCursor,
        );
        expect(
          [...mine.posts, ...rest.posts].map((p) => p.id).toSet().length,
          mine.posts.length + rest.posts.length,
        );
      },
    );

    test('count, byId and byIds agree with the world', () async {
      final r = await make(w);
      expect(
        await r.posts.countByAuthor(w.photographerId, kind: PostKind.work),
        w.posts.length,
      );
      final first = w.posts.first;
      expect(
        (await r.posts.byId(first['id'] as String))?.caption,
        first['caption'],
      );
      expect(await r.posts.byId('ctr_no_such_post'), isNull);
      expect(
        (await r.posts.byIds([...w.postIdsNewestFirst, 'ctr_no_such_post']))
            .keys
            .toSet(),
        w.postIdsNewestFirst.toSet(),
      );
    });

    test('like and save toggle the viewer\'s own markers', () async {
      final r = await make(w);
      final id = w.postIdsNewestFirst.first;
      await r.engagement.setLiked(r.viewer, id, true);
      await r.engagement.setSaved(r.viewer, id, true);
      final on = await r.engagement.engagementFor(r.viewer, id);
      expect((on.liked, on.saved), (true, true));
      expect(await r.engagement.savedAmong(r.viewer, w.postIdsNewestFirst), {
        id,
      });
      await r.engagement.setLiked(r.viewer, id, false);
      await r.engagement.setSaved(r.viewer, id, false);
      final off = await r.engagement.engagementFor(r.viewer, id);
      expect((off.liked, off.saved), (false, false));
    });

    test(
      'liking twice and unliking without a marker are both harmless',
      () async {
        final r = await make(w);
        final id = w.postIdsNewestFirst.last;
        await r.engagement.setLiked(r.viewer, id, false);
        await r.engagement.setLiked(r.viewer, id, true);
        await r.engagement.setLiked(r.viewer, id, true);
        expect((await r.engagement.engagementFor(r.viewer, id)).liked, isTrue);
        await r.engagement.setLiked(r.viewer, id, false);
        await r.engagement.setLiked(r.viewer, id, false);
        expect((await r.engagement.engagementFor(r.viewer, id)).liked, isFalse);
      },
    );
  });
}

void albumContract(String name, ContentReposFactory make) {
  group('Album contract (world): $name', () {
    final w = ContentWorld.load();
    test(
      'the photographer\'s visible album holds its posts in order',
      () async {
        final r = await make(w);
        final albums = await r.albums
            .watchAlbums(w.photographerId, includeEmpty: false)
            .first;
        final album = albums.singleWhere((a) => a.id == w.albumId);
        expect(
          (album.title, album.postCount, album.visible),
          (w.albumTitle, w.albumPostIds.length, true),
        );
        expect(
          (await r.posts.byAlbum(w.albumId)).posts.map((p) => p.id),
          w.albumPostIds,
        );
      },
    );

    test('the owner sees the album with includeEmpty too', () async {
      final r = await make(w, as: w.photographerId);
      final mine = await r.albums
          .watchAlbums(w.photographerId, includeEmpty: true)
          .first;
      expect(mine.map((a) => a.id), contains(w.albumId));
    });
  });
}

void awardContract(String name, ContentReposFactory make) {
  group('Award contract (world): $name', () {
    final w = ContentWorld.load();
    String pendingId() =>
        w.awards.firstWhere((a) => a['status'] == 'pending')['id'] as String;

    test('others see the approved award only, the tier counts it, and drafts are not theirs', () async {
      final r = await make(w);
      expect(
        (await r.awards.watchApproved(w.photographerId).first).map((a) => a.id),
        [w.approvedAwardId],
      );
      expect(
        (await r.awards.watchTier(w.photographerId).first)?.approvedCount,
        1,
      );
      expect(await r.awards.loadDraft(pendingId()), isNull);
    });

    test('the owner lists every award and loads one for editing', () async {
      final r = await make(w, as: w.photographerId);
      expect(
        (await r.awards.watchMine(w.photographerId).first)
            .map((a) => a.id)
            .toSet(),
        {for (final a in w.awards) a['id'] as String},
      );
      expect(
        (await r.awards.loadDraft(w.approvedAwardId))?.awardId,
        w.approvedAwardId,
      );
    });
  });
}

void badgeContract(String name, ContentReposFactory make) {
  group('Badge contract (world): $name', () {
    final w = ContentWorld.load();
    test('the catalogue is not empty and comes in display order', () async {
      final r = await make(w);
      final cat = await r.badges.catalog();
      expect(cat, isNotEmpty);
      final orders = cat.map((b) => b.order).toList();
      expect(orders, [...orders]..sort());
    });
  });
}

void spotContract(String name, ContentReposFactory make) {
  group('Spot contract (world): $name', () {
    final w = ContentWorld.load();
    test('hot puts the pinned spot first; the directory holds hidden spots, never archived ones', () async {
      final r = await make(w);
      final hot = await r.spots.hot('all');
      expect((hot.first.spotId, hot.first.pinned), (w.pinnedSpotId, true));
      expect(hot.map((e) => e.spotId), isNot(contains(w.hiddenSpotId)));
      final dir = (await r.spots.directory()).map((e) => e.spotId).toSet();
      expect(dir, containsAll([w.pinnedSpotId, w.hiddenSpotId]));
      expect(dir, isNot(contains(w.archivedSpotId)));
      expect((await r.spots.spot(w.pinnedSpotId))?.name, w.spots.first['name']);
    });
  });
}

void savedSpotContract(String name, ContentReposFactory make) {
  group('Saved spot contract (world): $name', () {
    final w = ContentWorld.load();
    test('the viewer lists the saved spots, the archived one flagged; check agrees', () async {
      final r = await make(w);
      final want = w.savedSpotIdsOf(r.viewer);
      expect(want, contains(w.archivedSpotId));
      final page = await r.saved.savedSpots(r.viewer, limit: 50);
      expect({for (final s in page.items) s.spotId}, want.toSet());
      expect(
        {for (final s in page.items) if (s.archived) s.spotId},
        {w.archivedSpotId},
      );
      expect(await r.saved.isSpotSaved(r.viewer, w.pinnedSpotId), isTrue);
      expect(await r.saved.isSpotSaved(r.viewer, 'ctr_no_such_spot'), isFalse);
    });
  });
}

void discoveryContract(String name, ContentReposFactory make) {
  group('Discovery contract (world): $name', () {
    final w = ContentWorld.load();
    test(
      'summaries know the world photographer and leave unknown ids out',
      () async {
        final r = await make(w);
        final got = await r.photographers.summaries([
          w.photographerId,
          'ctr_no_such_user',
        ]);
        expect(got.keys, [w.photographerId]);
      },
    );
  });
}

void allContentContracts(String name, ContentReposFactory make) {
  postContract(name, make);
  albumContract(name, make);
  awardContract(name, make);
  badgeContract(name, make);
  spotContract(name, make);
  savedSpotContract(name, make);
  discoveryContract(name, make);
}

/// The Fake adapters seeded with the world's content block.
Future<ContentRepos> fakeContentRepos(ContentWorld w, {String? as}) async {
  final now = DateTime.utc(2026, 12, 2, 3);
  final p = w.photographerId;
  final posts = <PostSummary>[];
  var position = 0;
  for (final (i, raw) in w.posts.indexed) {
    final id = raw['id'] as String;
    final inAlbum = raw['inAlbum'] == true;
    posts.add(
      PostSummary(
        id: id,
        kind: PostKind.work,
        authorId: p,
        photographerId: p,
        serviceId: w.serviceId,
        images: [
          PostImage(
            url: 'https://picsum.photos/seed/$id/1200/800',
            width: 1200,
            height: 800,
          ),
        ],
        caption: raw['caption'] as String,
        specialtyId: raw['specialtyId'] as String?,
        inPortfolio: true,
        albumId: inAlbum ? w.albumId : null,
        albumPosition: inAlbum ? ++position : null,
        createdAt: now.subtract(Duration(days: w.posts.length - i)),
      ),
    );
  }
  final spots = FakeSpotRepository();
  SpotEntry entry(Map<String, dynamic> s) => SpotEntry(
    spotId: s['id'] as String,
    name: s['name'] as String,
    city: s['city'] as String,
    areaCode: s['areaCode'] as String,
    cardUrl: null,
    lat: (s['lat'] as num).toDouble(),
    lng: (s['lng'] as num).toDouble(),
    radiusM: s['radiusM'] as int,
    seasonMonths: const [],
    inSeason: false,
    pinned: s['pinned'] == true,
    hidden: s['hidden'] == true,
    hotScore: 0,
    openSchedules: 0,
    providersWeek: 0,
    providersWeekend: 0,
    upcomingEvents: 0,
  );
  final saved = FakeSavedFollowRepository()
    ..spotEntries.addAll({for (final s in w.spots) s['id'] as String: entry(s)})
    ..archivedSpotIds.addAll([
      for (final s in w.spots)
        if (s['status'] == 'archived') s['id'] as String,
    ]);
  for (final row in (w.json['savedSpots'] as List? ?? const []).cast<Map>()) {
    saved.addSavedSpot(row['userId'] as String, row['spotId'] as String, now);
  }
  final active = w.spots.where((s) => s['status'] == 'active').toList();
  spots.seedRanking('all', [
    for (final s in active)
      if (s['pinned'] == true && s['hidden'] != true) entry(s),
  ]);
  spots.directoryEntries = [for (final s in active) entry(s)];
  for (final s in active) {
    spots.seedSpot(
      Spot(
        id: s['id'] as String,
        name: s['name'] as String,
        city: s['city'] as String,
        areaCode: s['areaCode'] as String,
        lat: (s['lat'] as num).toDouble(),
        lng: (s['lng'] as num).toDouble(),
        radiusM: s['radiusM'] as int,
        cover: null,
        description: '',
        tips: const [],
        seasonMonths: const [],
        pinned: s['pinned'] == true,
        hidden: s['hidden'] == true,
        archived: false,
        stats: const SpotStats(
          posts14d: 0,
          events: 0,
          bookings14d: 0,
          openSchedules: 0,
          providersWeek: 0,
          providersWeekend: 0,
        ),
      ),
    );
  }
  return (
    posts: FakePostRepository(posts),
    engagement: FakePostEngagementRepository(),
    albums: FakeAlbumRepository([
      AlbumSummary(
        id: w.albumId,
        photographerId: p,
        title: w.albumTitle,
        position: 1,
        postCount: w.albumPostIds.length,
        mediaCount: w.albumPostIds.length,
        visible: true,
      ),
    ]),
    awards: FakeAwardRepository(
      uid: as ?? 'ctr_customer',
      awards: [
        for (final a in w.awards)
          Award(
            id: a['id'] as String,
            photographerId: p,
            competition: a['competition'] as String,
            year: a['year'] as int,
            result: AwardResult.fromCode(a['result'])!,
            status: AwardStatus.fromCode(a['status']),
            createdAt: now,
          ),
      ],
    ),
    badges: FakeBadgeRepository(
      catalog: const [
        BadgeDefinition(
          id: 'new_member',
          name: 'Thành viên mới',
          description: 'd',
          icon: 'waving_hand',
          source: BadgeSource.system,
          audience: 'both',
          order: 40,
          hiddenWhenLocked: false,
          hasProgress: false,
        ),
        BadgeDefinition(
          id: 'top_rated',
          name: 'Được yêu thích',
          description: 'd',
          icon: 'star',
          source: BadgeSource.review,
          audience: 'photographer',
          order: 10,
          hiddenWhenLocked: false,
          hasProgress: true,
        ),
      ],
    ),
    spots: spots,
    photographers: FakePhotographerRepository([
      PhotographerSummary(id: p, displayName: 'Thợ ảnh $p'),
    ]),
    saved: saved,
    viewer: as ?? 'ctr_customer',
  );
}
