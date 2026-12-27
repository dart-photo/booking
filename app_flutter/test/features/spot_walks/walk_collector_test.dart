// test/features/spot_walks/walk_collector_test.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/offline_queue/folder_queue_store.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';
import 'package:photobooking/data/spot_walks/track/walk_track_file.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/spot_walks/track/walk_path.dart';
import '../../support/fake_consent_repository.dart';
import '../../support/fake_spot_repository.dart';
import '../../support/fake_spot_walks_repository.dart';

const _offline = ApiException(0, ApiException.network);

Spot _spot(
  String id, {
  MapPoint at = origin,
  int radiusM = 300,
  bool walkNeeded = true,
}) => Spot(
  id: id,
  name: 'Điểm $id',
  city: 'Q1',
  areaCode: 'q1',
  lat: at.lat,
  lng: at.lng,
  radiusM: radiusM,
  cover: null,
  description: '',
  tips: const [],
  seasonMonths: const [],
  pinned: false,
  hidden: false,
  archived: false,
  walkNeeded: walkNeeded,
  stats: const SpotStats(
    posts14d: 0,
    events: 0,
    bookings14d: 0,
    openSchedules: 0,
    providersWeek: 0,
    providersWeekend: 0,
  ),
);

/// Holds a lookup open until [gate] completes.
class _GatedWalks extends FakeSpotWalksRepository {
  Completer<void>? gate;
  final asked = Completer<void>();

  @override
  Future<List<SpotLookupHit>> lookup(MapPoint at) async {
    if (!asked.isCompleted) asked.complete();
    await gate?.future;
    return super.lookup(at);
  }
}

class _World {
  _World(this.dir, this.prefs) {
    container = _container();
  }

  final Directory dir;
  final SharedPreferences prefs;
  DateTime now = walkStart;
  final auth = FakeAuthRepository(initialUser: const AuthUser(uid: 'a'));
  final walks = _GatedWalks();
  final spots = FakeSpotRepository();
  late ProviderContainer container;

  ProviderContainer _container() => ProviderContainer(
    overrides: [
      appSupportDirProvider.overrideWithValue(dir),
      sharedPreferencesProvider.overrideWithValue(prefs),
      clockProvider.overrideWithValue(() => now),
      authRepositoryProvider.overrideWithValue(auth),
      spotWalksEnabledProvider.overrideWithValue(true),
      spotWalksRepositoryProvider.overrideWithValue(walks),
      consentRepositoryProvider.overrideWithValue(FakeConsentRepository()),
      spotRepositoryProvider.overrideWithValue(spots),
    ],
  );

  /// The app is killed and started again.
  Future<void> restart() async {
    container.dispose();
    container = _container();
    await ready();
  }

  /// The router watches who is signed in; without a listener it is paused.
  Future<void> ready() {
    container.listen(authStateProvider, (_, _) {});
    return container.read(authStateProvider.future);
  }

  Future<void> consent(bool granted, [String uid = 'a']) =>
      container.read(walkConsentProvider(uid).notifier).set(granted);

  WalkCollector get collector => container.read(walkCollectorProvider.notifier);
  bool get collecting => container.read(walkCollectorProvider);
  FolderQueueStore<WalkItem> get store => container.read(walkStoreProvider);
  Directory get root => Directory('${dir.path}/spot_walks');

  List<Directory> get folders => root.existsSync()
      ? root.listSync().whereType<Directory>().toList()
      : const [];

  Set<String> get files => {
    for (final f in folders)
      for (final e in f.listSync()) e.uri.pathSegments.last,
  };

  Future<List<WalkItem>> items([String uid = 'a']) => store.list(uid);

  Future<WalkTrack> track(WalkItem item) async => (await WalkTrackFile.read(
    File('${store.folderOf(item.clientId).path}/track.jsonl'),
  ))!;

  /// The raw track of the one session on disk, once the writes are done.
  Future<WalkTrack?> raw() async {
    await settle();
    final folder = folders.singleOrNull;
    return folder == null
        ? null
        : WalkTrackFile.read(File('${folder.path}/session.jsonl'));
  }

  /// Lets a changed provider reach the collector, and the disk catch up.
  Future<void> settle() async {
    await container.pump();
    await collector.idle;
    await container.pump();
  }

  LocationFix fix(MapPoint p, int t, {double acc = 8, bool mocked = false}) =>
      LocationFix(
        lat: p.lat,
        lng: p.lng,
        accuracyM: acc,
        at: walkStart.add(Duration(milliseconds: t)),
        mocked: mocked,
      );

  void play(WalkFeed feed, PathBuilder path) {
    for (final p in path.points) {
      now = walkStart.add(Duration(milliseconds: p.t));
      feed.add(fix(p.at, p.t, acc: p.acc));
    }
  }

  /// A whole session around [path].
  Future<void> walk(
    PathBuilder path, {
    Spot? target,
    WalkSource source = WalkSource.spotMap,
  }) async {
    final feed = collector.open('s', source, target: target);
    play(feed, path);
    await feed.close();
  }

  Future<WalkItem> seed(
    String id, {
    String uid = 'a',
    WalkItemState state = WalkItemState.candidate,
    String? target,
    double lengthM = 300,
    DateTime? createdAt,
  }) async {
    final item = WalkItem(
      clientId: id,
      ownerUid: uid,
      createdAt: createdAt ?? now,
      nextAttemptAt: createdAt ?? now,
      kind: target == null ? SpotWalkKind.newSpot : SpotWalkKind.fillGap,
      targetSpotId: target,
      state: state,
      lengthM: lengthM,
      source: WalkSource.spotMap,
    );
    await store.put(item);
    await WalkTrackFile(File('${store.folderOf(id).path}/track.jsonl'))
        .replace((PathBuilder(origin)..loop(600)).build());
    return item;
  }
}

SpotLookupHit _hit(String id, {bool walkNeeded = true}) => SpotLookupHit(
  spotId: id,
  name: 'Điểm $id',
  walkNeeded: walkNeeded,
  byBorder: false,
);

void main() {
  late _World w;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    w = _World(
      Directory.systemTemp.createTempSync('walk_collector'),
      await SharedPreferences.getInstance(),
    );
    await w.ready();
    await w.consent(true);
  });
  tearDown(() async {
    await w.settle();
    w.container.dispose();
    w.dir.deleteSync(recursive: true);
  });

  PathBuilder lake([double lengthM = 600]) =>
      PathBuilder(origin)..loop(lengthM);

  group('keeping a walk', () {
    test('without the consent a feed does nothing', () async {
      await w.consent(false);
      final feed = w.collector.open('s', WalkSource.spotMap);
      w.play(feed, lake());
      feed.pause();
      await w.settle();
      expect(w.collecting, isFalse);
      await feed.close();
      expect(w.root.existsSync(), isFalse);
      expect(w.walks.lookups, isEmpty);
    });

    test('a map opened for a moment leaves nothing', () async {
      final feed = w.collector.open('s', WalkSource.spotMap);
      await w.settle();
      expect(w.collecting, isTrue);
      await feed.close();
      await w.settle();
      expect(w.collecting, isFalse);
      expect(w.root.existsSync(), isFalse);
    });

    test('taking the consent back stops the next fix and deletes', () async {
      final feed = w.collector.open('s', WalkSource.spotMap);
      feed.add(w.fix(origin, 0));
      feed.add(w.fix(metres(20, 0), 10000));
      expect((await w.raw())!.points, hasLength(2));
      await w.consent(false);
      feed.add(w.fix(metres(40, 0), 20000));
      await w.settle();
      expect(w.folders, isEmpty);
      expect(w.collecting, isFalse);

      // Agreeing again does not revive the open feed.
      await w.consent(true);
      feed.add(w.fix(metres(60, 0), 30000));
      await feed.close();
      expect(w.folders, isEmpty);
    });

    test('taking the consent back deletes without another fix', () async {
      final feed = w.collector.open('s', WalkSource.spotMap);
      feed.add(w.fix(origin, 0));
      expect(await w.raw(), isNotNull);
      await w.consent(false);
      await w.settle();
      expect(w.folders, isEmpty);
      await feed.close();
    });

    test('signing out, or in as another user, ends the walk', () async {
      await w.consent(true, 'fake-1');
      final feed = w.collector.open('s', WalkSource.spotMap);
      feed.add(w.fix(origin, 0));
      expect(await w.raw(), isNotNull);
      await w.auth.registerWithEmail('b@x.vn', 'password1', 'B');
      await w.settle();
      expect(w.container.read(walkCollectAllowedProvider), isTrue);
      feed.add(w.fix(metres(20, 0), 10000));
      await feed.close();
      expect(w.folders, isEmpty);
    });

    test('near, vague and stale fixes are left out', () async {
      final feed = w.collector.open('s', WalkSource.spotMap);
      w.now = walkStart.add(const Duration(minutes: 1));
      feed
        ..add(w.fix(metres(-500, 0), -600000)) // the last known place
        ..add(w.fix(origin, 0))
        ..add(w.fix(metres(4, 0), 3000))
        ..add(w.fix(metres(30, 0), 6000, acc: 101))
        ..add(w.fix(metres(30, 0), 6000, acc: double.nan))
        ..add(w.fix(metres(30, 0), 9000, acc: 100, mocked: true));
      final points = (await w.raw())!.points;
      expect(points.map((p) => p.t), [0, 9000]);
      expect(points.map((p) => p.mock), [false, true]);
      await feed.close();
    });

    test('a fix without a time is read as now', () async {
      final feed = w.collector.open('s', WalkSource.jobRoute);
      feed.add(LocationFix(lat: origin.lat, lng: origin.lng, accuracyM: 8));
      w.now = walkStart.add(const Duration(seconds: 16));
      final p = metres(20, 0);
      feed.add(LocationFix(lat: p.lat, lng: p.lng, accuracyM: 8));
      expect((await w.raw())!.points.map((p) => p.t), [0, 16000]);
      await feed.close();
    });

    test('standing still for a photo does not cut the walk', () async {
      final feed = w.collector.open('s', WalkSource.spotMap);
      for (var s = 0; s <= 180; s += 5) {
        w.now = walkStart.add(Duration(seconds: s));
        feed.add(w.fix(metres(s.isEven ? 0 : 2, 0), s * 1000));
      }
      expect((await w.raw())!.points.map((p) => p.t), [
        0,
        40000,
        80000,
        120000,
        160000,
      ]);
      await feed.close();
    });

    test('a pause is a break', () async {
      final feed = w.collector.open('s', WalkSource.spotMap)
        ..add(w.fix(origin, 0))
        ..add(w.fix(metres(10, 0), 5000))
        ..pause()
        ..pause()
        ..add(w.fix(metres(20, 0), 10000));
      final track = (await w.raw())!;
      expect(track.points, hasLength(3));
      expect(track.breaks, {2});
      await feed.close();
    });

    test('of two maps in a session the more important one counts', () async {
      final job = w.collector.open('s', WalkSource.jobRoute);
      job.add(w.fix(origin, 0));
      final meet = w.collector.open('s', WalkSource.meetMap);
      job.add(w.fix(metres(10, 0), 1000));
      meet.add(w.fix(metres(20, 0), 2000));
      await meet.close();
      await w.settle();
      expect(w.collecting, isTrue);
      meet.add(w.fix(metres(25, 0), 2500));
      job.add(w.fix(metres(30, 0), 3000));
      expect((await w.raw())!.points.map((p) => p.t), [0, 2000, 3000]);
      await job.close();
      await job.close();
      await w.settle();
      expect(w.collecting, isFalse);
      expect(w.folders, isEmpty);
    });

    test('ends at 5,000 points until the map is opened again', () async {
      final feed = w.collector.open('s', WalkSource.spotMap);
      // To and fro at a quick walk: the limit comes just before 3 hours.
      for (var i = 0; i < walkMaxPoints + 5; i++) {
        feed.add(w.fix(metres(i.isEven ? 0 : 5.5, 0), i * 2100));
      }
      await feed.close();
      expect(w.collecting, isFalse);
      final kept = (await w.items()).single;
      final track = await w.track(kept);
      expect(track.points.length, lessThanOrEqualTo(walkMaxPoints));
      final cut = track.startedAt.difference(walkStart).inMilliseconds;
      expect(cut + track.points.last.t, lessThan(walkMaxPoints * 2100));

      final again = w.collector.open('s', WalkSource.spotMap);
      await w.settle();
      expect(w.collecting, isTrue);
      await again.close();
    });

    test('ends after 3 hours', () async {
      final feed = w.collector.open('s', WalkSource.spotMap)
        ..add(w.fix(origin, 0));
      final late = walkMaxDuration.inMilliseconds + 1;
      w.now = walkStart.add(Duration(milliseconds: late));
      feed.add(w.fix(metres(50, 0), late));
      await w.settle();
      expect(w.collecting, isFalse);
      feed.add(w.fix(metres(90, 0), late + 1000));
      await feed.close();
      expect(w.folders, isEmpty);
    });

    test('a disk that refuses ends the walk, not the map', () async {
      w.root.createSync();
      w.root.deleteSync();
      File(w.root.path).writeAsStringSync('in the way');
      final feed = w.collector.open('s', WalkSource.spotMap);
      w.play(feed, lake());
      await w.settle();
      expect(w.collecting, isFalse);
      await feed.close();
      expect(w.walks.lookups, isEmpty);
    });
  });

  group('when the map closes', () {
    final target = _spot('t');

    test('a spot that lacks data: a fill, without the network', () async {
      final asked = <WalkItem>[];
      w.container.listen(walkSessionFinishedProvider, (_, next) {
        if (next.value case final item?) asked.add(item);
      });
      await w.walk(lake(), target: target);
      final item = (await w.items()).single;
      expect(item.state, WalkItemState.candidate);
      expect(item.kind, SpotWalkKind.fillGap);
      expect(item.targetSpotId, 't');
      expect(item.targetSpotName, 'Điểm t');
      expect(item.targetNeedsPhoto, isTrue);
      expect(item.source, WalkSource.spotMap);
      expect(item.lengthM, closeTo(600, 10));
      expect((await w.track(item)).lengthM, closeTo(item.lengthM, 0.01));
      expect(w.files, {'item.json', 'track.jsonl'});
      expect(w.walks.lookups, isEmpty);
      await w.settle();
      expect(asked, [item]);
    });

    test('the borders on disk decide, not the circle', () async {
      final ring = [
        metres(-10, -150),
        metres(60, -150),
        metres(60, 150),
        metres(-10, 150),
      ];
      Directory('${w.dir.path}/viewpoints_cache').createSync();
      File('${w.dir.path}/viewpoints_cache/t.json').writeAsStringSync(
        jsonEncode({
          'fetchedAt': walkStart.toIso8601String(),
          'data': {
            'spotId': 't',
            'zones': <Object?>[],
            'floors': <Object?>[],
            'paths': <Object?>[],
            'attribution': '',
            'viewpoints': <Object?>[],
            'borders': [
              [
                for (final p in ring) {'lat': p.lat, 'lng': p.lng},
              ],
            ],
          },
        }),
      );
      await w.walk(lake(1200), target: target);
      // The circle would keep about 880 of the 1,200 m.
      expect((await w.items()).single.lengthM, inInclusiveRange(250, 600));
    });

    test('a spot with everything, or none: asks what is there', () async {
      await w.walk(
        lake(),
        target: _spot('t', at: metres(5000, 0), walkNeeded: false),
      );
      await w.walk(lake());
      expect(w.walks.lookups, hasLength(2));
      // The middle of the walk, not where it started.
      expect(distanceM(w.walks.lookups.last, metres(95, 0)), lessThan(30));
      for (final item in await w.items()) {
        expect(item.state, WalkItemState.candidate);
        expect(item.kind, SpotWalkKind.newSpot);
        expect(item.targetSpotId, isNull);
        expect(item.lengthM, closeTo(400, 15));
      }
      expect(w.files, {'item.json', 'track.jsonl'});
    });

    test('a walk at a spot with everything is nothing to add', () async {
      await w.walk(lake(), target: _spot('t', walkNeeded: false));
      expect(w.walks.lookups, isEmpty);
      expect(w.folders, isEmpty);
    });

    test('the lookup finds a spot that lacks data', () async {
      w.walks.hits = [_hit('full', walkNeeded: false), _hit('x')];
      w.spots.seedSpot(_spot('x', at: metres(95, 0), radiusM: 100));
      await w.walk(lake());
      final item = (await w.items()).single;
      expect(item.kind, SpotWalkKind.fillGap);
      expect(item.targetSpotId, 'x');
      expect(item.state, WalkItemState.candidate);
      expect(w.files, {'item.json', 'track.jsonl'});
    });

    test('the lookup finds a spot with everything', () async {
      w.walks.hits = [_hit('x', walkNeeded: false)];
      await w.walk(lake());
      expect(w.folders, isEmpty);
    });

    test('no network: kept unseen, asked again later', () async {
      final asked = <WalkItem>[];
      w.collector.finished.listen(asked.add);
      w.walks.lookupError = _offline;
      await w.walk(lake());
      var item = (await w.items()).single;
      expect(item.state, WalkItemState.unresolved);
      expect(w.files, {'item.json', 'track.jsonl'});

      await w.collector.resolvePending();
      expect((await w.items()).single, item);

      w.walks.lookupError = null;
      await w.restart();
      await Future.wait([
        w.collector.resolvePending(),
        w.collector.resolvePending(),
      ]);
      item = (await w.items()).single;
      expect(item.state, WalkItemState.candidate);
      expect(item.kind, SpotWalkKind.newSpot);
      expect(w.walks.lookups, hasLength(3));
      expect(asked, isEmpty);
    });

    test('a pending walk at a finished spot is deleted', () async {
      await w.seed('p', state: WalkItemState.unresolved);
      w.walks.hits = [_hit('x', walkNeeded: false)];
      await w.collector.resolvePending();
      expect(w.folders, isEmpty);
    });

    test('nothing leaves the phone once the consent is gone', () async {
      await w.seed('p', state: WalkItemState.unresolved);
      await w.consent(false);
      await w.collector.resolvePending();
      expect(w.walks.lookups, isEmpty);
    });

    test('no stretch of walking keeps nothing', () async {
      await w.walk(
        PathBuilder(origin)..walk(metres(5000, 0), kmh: 30),
        target: target,
      );
      await w.walk(PathBuilder(origin)..walk(metres(1000, 0)));
      expect(w.folders, isEmpty);
      expect(w.walks.lookups, isEmpty);
    });

    test('a longer walk replaces the one waiting for the spot', () async {
      await w.seed('short', target: 't', lengthM: 300);
      await w.seed('elsewhere', target: 'u', lengthM: 300);
      await w.walk(lake(), target: target);
      final mine = (await w.items()).where((i) => i.targetSpotId == 't');
      expect(mine.single.lengthM, closeTo(600, 10));
      expect(await w.items(), hasLength(2));

      await w.walk(lake(450), target: target);
      expect((await w.items()).where((i) => i.targetSpotId == 't'), [
        mine.single,
      ]);
      expect(w.folders, hasLength(2));
    });

    test('a walk already sent for the spot is enough', () async {
      final sent = await w.seed(
        'sent',
        target: 't',
        state: WalkItemState.queued,
        lengthM: 250,
      );
      await w.walk(lake(), target: target);
      expect(await w.items(), [sent]);
      expect(w.folders, hasLength(1));
    });

    test('the consent taken back during the lookup', () async {
      w.walks.gate = Completer();
      final closing = w.walk(lake());
      await w.walks.asked.future;
      await w.consent(false);
      w.walks.gate!.complete();
      await closing;
      expect(w.folders, isEmpty);
    });

    test('a drop during the lookup', () async {
      w.walks.gate = Completer();
      final closing = w.walk(lake());
      await w.walks.asked.future;
      await w.collector.drop('a', everything: false);
      w.walks.gate!.complete();
      await closing;
      expect(w.folders, isEmpty);
    });
  });

  group('cleaning up', () {
    test('a walk cut off by a kill is finished, not continued', () async {
      final feed = w.collector.open('s', WalkSource.jobRoute);
      w.collector.open('s', WalkSource.spotMap, target: _spot('t'));
      w.play(feed, PathBuilder(origin)); // not the map that counts
      final map = w.collector.open('s', WalkSource.meetMap);
      w.play(map, lake());
      expect((await w.raw())!.points, isNotEmpty);
      await w.restart();
      expect(await w.items(), isEmpty);
      await w.collector.recover();
      final item = (await w.items()).single;
      expect(item.kind, SpotWalkKind.fillGap);
      expect(item.source, WalkSource.meetMap);
      expect(w.files, {'item.json', 'track.jsonl'});
      expect(w.collecting, isFalse);
    });

    test('a map joining later is remembered for the next run', () async {
      final job = w.collector.open('s', WalkSource.jobRoute);
      job.add(w.fix(origin, 0));
      w.play(
        w.collector.open('s', WalkSource.spotMap, target: _spot('t')),
        lake(),
      );
      await w.settle();
      await w.restart();
      await w.collector.recover();
      final item = (await w.items()).single;
      expect(item.source, WalkSource.spotMap);
      expect(item.targetSpotId, 't');
    });

    test('recover leaves a walk being made alone', () async {
      final feed = w.collector.open('s', WalkSource.spotMap);
      feed.add(w.fix(origin, 0));
      await w.settle();
      await w.collector.recover();
      feed.add(w.fix(metres(10, 0), 5000));
      expect((await w.raw())!.points, hasLength(2));
      await feed.close();
    });

    test('recover deletes raw tracks that may not be used', () async {
      Future<void> cutOff() async {
        await w.consent(true);
        final feed = w.collector.open('s', WalkSource.spotMap);
        feed.add(w.fix(origin, 0));
        await w.settle();
        await w.restart();
        expect(w.folders, hasLength(1));
      }

      await cutOff();
      await w.consent(false);
      await w.collector.recover();
      expect(w.folders, isEmpty);

      await cutOff();
      await w.auth.registerWithEmail('b@x.vn', 'password1', 'B');
      await w.restart();
      await w.collector.recover();
      expect(w.folders, isEmpty);
    });

    test('recover without a signed-in user touches nothing', () async {
      await w.seed(
        'old',
        createdAt: walkStart.subtract(const Duration(days: 9)),
      );
      await w.auth.signOut();
      await w.restart();
      await w.collector.recover();
      expect(w.folders, hasLength(1));
    });

    test('a session left next to its saved walk is deleted', () async {
      final item = await w.seed('done');
      File('${w.store.folderOf('done').path}/session.jsonl')
          .writeAsStringSync('{}');
      await w.collector.recover();
      expect(w.files, {'item.json', 'track.jsonl'});
      expect(await w.items(), [item]);
    });

    test('walks nobody sent go after 7 days, sent ones stay', () async {
      final old = walkStart.subtract(const Duration(days: 7, minutes: 1));
      await w.seed('c', createdAt: old);
      await w.seed('u', createdAt: old, state: WalkItemState.unresolved);
      await w.seed('q', createdAt: old, state: WalkItemState.queued);
      await w.seed('f', createdAt: old, state: WalkItemState.needsFix);
      await w.seed(
        'new',
        createdAt: walkStart.subtract(const Duration(days: 6)),
      );
      await w.collector.recover();
      expect(
        (await w.items()).map((i) => i.clientId),
        unorderedEquals(['q', 'f', 'new']),
      );
    });

    test('drop keeps what was sent, or nothing', () async {
      await w.seed('c');
      await w.seed('u', state: WalkItemState.unresolved);
      await w.seed('q', state: WalkItemState.queued);
      await w.seed('b', uid: 'b');
      final feed = w.collector.open('s', WalkSource.spotMap);
      feed.add(w.fix(origin, 0));
      await w.settle();
      expect(w.folders, hasLength(5));

      await w.collector.drop('a', everything: false);
      expect((await w.items()).map((i) => i.clientId), ['q']);
      expect(w.folders, hasLength(2));
      feed.add(w.fix(metres(10, 0), 5000));
      await feed.close();
      expect(w.folders, hasLength(2));

      await w.collector.drop('a', everything: true);
      expect(await w.items(), isEmpty);
      expect((await w.items('b')).single.clientId, 'b');
    });
  });

  test('WalkItem goes through JSON unchanged and says no place', () {
    final item = WalkItem(
      clientId: 'c',
      ownerUid: 'a',
      createdAt: walkStart,
      kind: SpotWalkKind.newSpot,
      state: WalkItemState.needsFix,
      step: WalkItemStep.submit,
      lengthM: 321.5,
      trimHeadM: 20,
      trimTailM: 10,
      name: 'Hồ sau nhà',
      description: 'Yên tĩnh',
      areaCode: 'q1',
      areaName: 'Quận 1',
      photo: QueuedPhoto(
        n: 0,
        fileName: 'p0.jpg',
        sizeBytes: 9,
        capturedAt: walkStart,
      ),
      lastError: const QueueError('contact_leak', field: 'name'),
      source: WalkSource.meetMap,
      attempts: 2,
      nextAttemptAt: walkStart,
    );
    final json = jsonDecode(jsonEncode(item.toJson())) as Map<String, Object?>;
    expect(WalkItem.fromJson(json), item);
    expect(item.toString(), isNot(contains('Hồ')));
  });
}
