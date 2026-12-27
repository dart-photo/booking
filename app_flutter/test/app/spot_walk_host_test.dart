// test/app/spot_walk_host_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/app/spot_walk_host.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/track/walk_track_file.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/spot_walks/track/walk_path.dart';
import '../support/fake_consent_repository.dart';
import '../support/fake_spot_repository.dart';
import '../support/fake_spot_walks_repository.dart';
import '../support/fake_viewpoints_repository.dart';

/// Who is signed in, said by the test; nobody knows until [say].
class _Auth extends FakeAuthRepository {
  final _states = StreamController<AuthUser?>.broadcast();
  AuthUser? _user;

  void say(String? uid) {
    _user = uid == null ? null : AuthUser(uid: uid);
    _states.add(_user);
  }

  @override
  AuthUser? get currentUser => _user;

  @override
  Stream<AuthUser?> authStateChanges() => _states.stream;
}

void main() {
  late Directory dir;
  late WalkQueueStore store;
  late _Auth auth;
  late FakeSpotWalksRepository walks;
  late FakeConsentRepository consents;
  late SharedPreferences prefs;
  late DateTime now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    dir = Directory.systemTemp.createTempSync('walk_host_');
    store = WalkQueueStore(dir);
    auth = _Auth();
    walks = FakeSpotWalksRepository();
    consents = FakeConsentRepository();
    now = walkStart;
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> seed(String id, String uid, WalkItemState state) async {
    final track = (PathBuilder(origin)..loop(600)).build();
    await store.put(
      WalkItem(
        clientId: id,
        ownerUid: uid,
        createdAt: now,
        nextAttemptAt: now,
        kind: SpotWalkKind.newSpot,
        name: 'Bờ kè',
        state: state,
        lengthM: track.lengthM,
        source: WalkSource.spotMap,
      ),
    );
    await WalkTrackFile(File('${store.folderOf(id).path}/track.jsonl'))
        .replace(track);
  }

  /// All in real time: the disk does not move in the fake one.
  void hostTest(String name, Future<void> Function(WidgetTester) body) =>
      testWidgets(
        name,
        (tester) => tester.runAsync(() async {
          await body(tester);
          await tester.pumpWidget(const SizedBox());
        }),
        timeout: const Timeout(Duration(seconds: 20)),
      );

  Set<String> folders() {
    final root = Directory('${dir.path}/spot_walks');
    if (!root.existsSync()) return {};
    return {
      for (final d in root.listSync())
        d.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
    };
  }

  Future<ProviderContainer> open(
    WidgetTester tester, {
    bool enabled = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSupportDirProvider.overrideWithValue(dir),
          walkStoreProvider.overrideWithValue(store),
          sharedPreferencesProvider.overrideWithValue(prefs),
          clockProvider.overrideWithValue(() => now),
          authRepositoryProvider.overrideWithValue(auth),
          spotWalksEnabledProvider.overrideWithValue(enabled),
          spotWalksRepositoryProvider.overrideWithValue(walks),
          consentRepositoryProvider.overrideWithValue(consents),
          queueFileApiProvider.overrideWithValue(
            FakeStaffViewpointsRepository(),
          ),
          spotRepositoryProvider.overrideWithValue(FakeSpotRepository()),
        ],
        child: const SpotWalkHost(child: SizedBox()),
      ),
    );
    return ProviderScope.containerOf(tester.element(find.byType(SizedBox)));
  }

  /// Lets the disk and the providers catch up until [done] holds.
  Future<void> until(WidgetTester tester, bool Function() done) async {
    for (var i = 0; i < 200 && !done(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await tester.pump();
    }
    expect(done(), isTrue);
  }

  /// Long enough for work that should not happen to show.
  Future<void> quiet(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await tester.pump();
    }
  }

  Future<void> consent(ProviderContainer c, String uid) =>
      c.read(walkConsentProvider(uid).notifier).set(true);

  void feed(WalkFeed feed) {
    for (final p in (PathBuilder(origin)..loop(600)).points) {
      now = walkStart.add(Duration(milliseconds: p.t));
      feed.add(LocationFix(lat: p.lat, lng: p.lng, accuracyM: p.acc, at: now));
    }
  }

  hostTest('signing in sends, finishes an interrupted walk and looks up '
      'the unresolved', (tester) async {
    await seed('sent', 'a', WalkItemState.queued);
    await seed('paused', 'a', WalkItemState.pausedAuth);
    await seed('later', 'a', WalkItemState.candidate);
    await seed('unknown', 'a', WalkItemState.unresolved);
    final cut = store.folderOf('cut')..createSync(recursive: true);
    File('${cut.path}/session.json')
        .writeAsStringSync('{"ownerUid":"a","source":"spotMap"}');
    await WalkTrackFile(File('${cut.path}/session.jsonl'))
        .replace((PathBuilder(origin)..loop(600)).build());
    final c = await open(tester);
    await consent(c, 'a');
    auth.say('a');
    await until(
      tester,
      () => walks.submits.length == 2 && walks.lookups.length == 2,
    );
    await quiet(tester);
    expect(walks.submits.map((s) => s.clientId), {'sent', 'paused'});
    expect(folders(), {'later', 'unknown', 'cut'});
    final left = await store.list('a');
    expect(left.map((i) => i.state).toSet(), {WalkItemState.candidate});
    expect(
      File('${store.folderOf('cut').path}/session.jsonl').existsSync(),
      isFalse,
    );
  });

  hostTest('nothing is deleted or sent while the account is unknown', (
    tester,
  ) async {
    await seed('w1', 'a', WalkItemState.queued);
    await seed('w2', 'b', WalkItemState.candidate);
    await open(tester);
    await quiet(tester);
    expect(folders(), {'w1', 'w2'});
    expect(walks.submits, isEmpty);
  });

  hostTest('signing out with a map open deletes and stops the recording', (
    tester,
  ) async {
    await seed('w1', 'a', WalkItemState.candidate);
    final c = await open(tester);
    await consent(c, 'a');
    auth.say('a');
    await quiet(tester);
    final map = c
        .read(walkCollectorProvider.notifier)
        .open('s', WalkSource.spotMap);
    feed(map);
    await until(tester, () => folders().length == 2);

    auth.say(null);
    await until(tester, () => folders().isEmpty);
    expect(c.read(walkCollectorProvider), isFalse);
    feed(map);
    await map.close();
    await quiet(tester);
    expect(folders(), isEmpty);
    expect(walks.submits, isEmpty);
  });

  hostTest('another account: the walks of the first are deleted, never '
      'sent', (tester) async {
    await seed('b1', 'b', WalkItemState.queued);
    final c = await open(tester);
    auth.say('b');
    await until(tester, () => walks.submits.length == 1);
    // Queued, but the engine of b has not looked again yet.
    await seed('b2', 'b', WalkItemState.queued);
    await seed('b3', 'b', WalkItemState.candidate);
    await seed('c1', 'c', WalkItemState.queued);
    auth.say('c');
    await until(tester, () => folders().isEmpty);
    c.read(appResumeSignalProvider).resumed();
    await quiet(tester);
    expect(walks.submits.map((s) => s.clientId), ['b1', 'c1']);
  });

  hostTest('walks an earlier run did not get to delete go at the next '
      'start', (tester) async {
    await seed('a1', 'a', WalkItemState.queued);
    await seed('b1', 'b', WalkItemState.candidate);
    await open(tester);
    auth.say('b');
    await until(tester, () => !folders().contains('a1'));
    await quiet(tester);
    expect(folders(), {'b1'});
    expect(walks.submits, isEmpty);
    auth.say(null);
    await until(tester, () => folders().isEmpty);
  });

  hostTest('switched off: nothing new is kept, what was sent still goes', (
    tester,
  ) async {
    await seed('w1', 'a', WalkItemState.queued);
    final c = await open(tester, enabled: false);
    await consent(c, 'a');
    auth.say('a');
    await until(tester, () => walks.submits.length == 1);
    feed(c.read(walkCollectorProvider.notifier).open('s', WalkSource.spotMap));
    await until(tester, () => folders().isEmpty);
    await quiet(tester);
    expect(folders(), isEmpty);
  });

  hostTest('a consent the server missed goes at the next start or resume, '
      'also while walks are off', (tester) async {
    consents.offline = true;
    final c = await open(tester, enabled: false);
    auth.say('a');
    await quiet(tester);
    expect(consents.attempts, 0);
    await consent(c, 'a');
    await until(tester, () => consents.attempts == 1);

    consents.offline = false;
    c.read(appResumeSignalProvider).resumed();
    await until(tester, () => consents.puts.length == 1);

    consents.offline = true;
    await c.read(walkConsentProvider('a').notifier).set(false);
    await until(tester, () => consents.attempts == 3);
    await tester.pumpWidget(const SizedBox());
    consents.offline = false;
    await open(tester, enabled: false);
    auth.say('a');
    await until(tester, () => consents.puts.length == 2);
    expect(consents.puts.last.granted, isFalse);
  });

  hostTest('a sent walk waits for the consent to reach the server', (
    tester,
  ) async {
    await seed('w1', 'a', WalkItemState.queued);
    consents.offline = true;
    final c = await open(tester);
    await consent(c, 'a');
    auth.say('a');
    await quiet(tester);
    expect(walks.submits, isEmpty);
    expect(folders(), {'w1'});

    consents.offline = false;
    now = now.add(const Duration(hours: 1));
    c.read(appResumeSignalProvider).resumed();
    await until(tester, () => walks.submits.length == 1);
    expect(consents.puts.single.granted, isTrue);
  });

  hostTest('walks a withdrawal did not get to delete go at the next start', (
    tester,
  ) async {
    await seed('unsent', 'a', WalkItemState.candidate);
    await seed('sent', 'a', WalkItemState.queued);
    final c = await open(tester);
    await c.read(walkConsentProvider('a').notifier).set(false);
    auth.say('a');
    await until(tester, () => folders().isEmpty);
    expect(walks.submits.map((s) => s.clientId), ['sent']);
  });

  hostTest('an app resume sends what became due', (tester) async {
    await seed('w1', 'a', WalkItemState.candidate);
    final c = await open(tester);
    auth.say('a');
    await quiet(tester);
    await seed('w1', 'a', WalkItemState.queued);
    c.read(appResumeSignalProvider).resumed();
    await until(tester, () => walks.submits.length == 1);
  });
}
