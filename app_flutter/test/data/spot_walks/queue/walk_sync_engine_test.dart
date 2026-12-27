// test/data/spot_walks/queue/walk_sync_engine_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/queue_file_api.dart';
import 'package:photobooking/data/offline_queue/queue_entry.dart';
import 'package:photobooking/data/offline_queue/queue_runner.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/queue/walk_sync_engine.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/track/walk_track_file.dart';

import '../../../support/fake_spot_walks_repository.dart';
import '../../../support/fake_viewpoints_repository.dart';
import '../track/walk_path.dart';

const _uid = 'a';
const _network = ApiException(0, ApiException.network);

class _Walks extends FakeSpotWalksRepository {
  /// Runs while a submit is on its way.
  Future<void> Function()? during;

  /// Answers of the next submits by `clientId`; the default is a success.
  final refusals = <String, ApiException>{};

  @override
  Future<SpotWalk> submit(
    Map<String, Object?> body, {
    required String clientId,
  }) async {
    await during?.call();
    final walk = await super.submit(body, clientId: clientId);
    if (refusals[clientId] case final e?) throw e;
    return walk;
  }
}

class _Files extends FakeStaffViewpointsRepository {
  _Files({super.now});
  final purposes = <ImagePurpose>[];
  void Function()? afterStore;

  @override
  Future<int> postToStore(FileTicket ticket, File jpeg) async {
    final status = await super.postToStore(ticket, jpeg);
    afterStore?.call();
    return status;
  }

  @override
  Future<FileTicket> createPhotoFile({
    ImagePurpose purpose = ImagePurpose.viewpointPhoto,
    required int sizeBytes,
    required String idempotencyKey,
  }) {
    purposes.add(purpose);
    return super.createPhotoFile(
      purpose: purpose,
      sizeBytes: sizeBytes,
      idempotencyKey: idempotencyKey,
    );
  }
}

void main() {
  late Directory root;
  late WalkQueueStore store;
  late _Walks walks;
  late _Files files;
  late DateTime t;
  AuthUser? user;

  setUp(() {
    root = Directory.systemTemp.createTempSync('walk_sync_');
    store = WalkQueueStore(root);
    walks = _Walks();
    t = walkStart;
    files = _Files(now: () => t);
    user = const AuthUser(uid: _uid);
  });
  tearDown(() => root.deleteSync(recursive: true));

  WalkSyncEngine engine({Future<bool> Function(String uid)? consent}) =>
      WalkSyncEngine(
        consentSynced: consent ?? (_) async => true,
        walks: walks,
        files: files,
        store: store,
        currentUser: () => user,
        now: () => t,
        random: () => 1,
      );

  File file(String id, String name) => File('${store.folderOf(id).path}/$name');

  /// A walk of 600 m in a straight line, a point every 5 s.
  Future<WalkItem> seed(
    String id, {
    WalkItemState state = WalkItemState.candidate,
    bool fill = false,
    bool photo = false,
    Duration age = Duration.zero,
  }) async {
    final at = t.subtract(age);
    final track = (PathBuilder(origin)..walk(metres(600, 0))).build();
    final item = WalkItem(
      clientId: id,
      ownerUid: _uid,
      createdAt: at,
      nextAttemptAt: at,
      kind: fill ? SpotWalkKind.fillGap : SpotWalkKind.newSpot,
      targetSpotId: fill ? 'spot1' : null,
      targetSpotName: fill ? 'Hồ Đá' : null,
      state: state,
      lengthM: track.lengthM,
      name: fill ? null : 'Bờ kè',
      description: fill ? null : 'Có bậc thang',
      areaCode: fill ? null : 'q1',
      photo: photo
          ? QueuedPhoto(n: 0, fileName: 'p0.jpg', sizeBytes: 3, capturedAt: at)
          : null,
      source: WalkSource.spotMap,
    );
    await store.put(item);
    await WalkTrackFile(file(id, 'track.jsonl')).replace(track);
    if (photo) file(id, 'p0.jpg').writeAsBytesSync([1, 2, 3]);
    return item;
  }

  Future<WalkItem> stored(String id) async => (await store.read(id))!;

  test('waits until the server has the answer to collecting walks', () async {
    var synced = false;
    final asked = <String>[];
    final en = engine(
      consent: (uid) async {
        asked.add(uid);
        return synced;
      },
    );
    await en.sendWalk(await seed('w1', photo: true));
    await en.runOnce(_uid);
    expect(asked, [_uid]);
    expect(files.purposes, isEmpty);
    expect(walks.submits, isEmpty);
    final waiting = await stored('w1');
    expect(waiting.state, WalkItemState.queued);
    expect(waiting.attempts, 1);

    synced = true;
    t = waiting.nextAttemptAt;
    await en.runOnce(_uid);
    expect(walks.submits.single.clientId, 'w1');
  });

  /// Sends a walk the server answers with [e].
  Future<WalkItem> refused(ApiException e, {String id = 'w1'}) async {
    walks.refusals[id] = e;
    final en = engine();
    await en.sendWalk(await seed(id));
    await en.runOnce(_uid);
    return stored(id);
  }

  group('sending', () {
    test('the photo, then the walk, then nothing is left', () async {
      final e = engine();
      await e.sendWalk(await seed('w1', photo: true));
      final run = await e.runOnce(_uid);

      expect((run as SyncDone).sent, 1);
      expect(run.pending, 0);
      expect(files.purposes, [ImagePurpose.spotPhoto]);
      expect(files.filesCompleted, {'file_w1-p0-0'});
      final (:body, :clientId) = walks.submits.single;
      expect(clientId, 'w1');
      final points = body['points']! as List;
      expect({...body}..remove('points'), {
        'clientId': 'w1',
        'kind': 'new_spot',
        'name': 'Bờ kè',
        'description': 'Có bậc thang',
        'areaCode': 'q1',
        'coverFileId': 'file_w1-p0-0',
        'publicPlace': true,
        'startedAt': walkStart.toIso8601String(),
        'endedAt': walkStart
            .add(Duration(milliseconds: (points.last as Map)['t'] as int))
            .toIso8601String(),
      });
      expect(store.folderOf('w1').existsSync(), isFalse);
    });

    test('a fill names its spot and nothing of a new one', () async {
      final e = engine();
      await e.sendWalk((await seed('w1', fill: true)).copyWith(name: 'x'));
      await e.runOnce(_uid);
      final body = walks.submits.single.body;
      expect(body['kind'], 'fill_gap');
      expect(body['targetSpotId'], 'spot1');
      expect(body.keys, isNot(contains('name')));
      expect(body.keys, isNot(contains('coverFileId')));
      expect(files.calls, isEmpty);
    });

    test('what was trimmed is off the disk before any call', () async {
      final item = await seed('w1');
      final full = (await store.track('w1'))!;
      // Not started: nothing can go out.
      await engine().sendWalk(item.copyWith(trimHeadM: 100, trimTailM: 200));
      expect(walks.submits, isEmpty);

      final kept = (await store.track('w1'))!;
      expect(kept.lengthM, inInclusiveRange(280, 301));
      final raw = file('w1', 'track.jsonl').readAsStringSync();
      expect(raw, isNot(contains('"lng":${full.points.first.lng},')));
      expect(raw, isNot(contains('"lng":${full.points.last.lng},')));
      final queued = await stored('w1');
      expect(queued.state, WalkItemState.queued);
      expect(queued.lengthM, kept.lengthM);
      expect((queued.trimHeadM, queued.trimTailM), (0, 0));

      await engine().runOnce(_uid);
      final points = walks.submits.single.body['points']! as List;
      expect(points, hasLength(kept.points.length));
      expect((points.first as Map)['t'], 0);
    });

    test('trims that leave nothing change nothing', () async {
      final item = await seed('w1');
      final before = file('w1', 'track.jsonl').readAsStringSync();
      await expectLater(
        engine().sendWalk(item.copyWith(trimHeadM: 400, trimTailM: 400)),
        throwsArgumentError,
      );
      expect(await stored('w1'), item);
      expect(file('w1', 'track.jsonl').readAsStringSync(), before);
    });

    test('only what the user sent goes out', () async {
      for (final s in WalkItemState.values) {
        if (s != WalkItemState.queued) await seed(s.name, state: s);
      }
      final run = await engine().runOnce(_uid);
      expect((run as SyncDone).sent, 0);
      expect(walks.submits, isEmpty);
      expect(await store.list(_uid), hasLength(4));
    });

    test('sendWalk sends at once while the engine runs', () async {
      final e = engine()..start(_uid);
      addTearDown(e.stop);
      final item = await seed('w1');
      final gone = store.watch(_uid).firstWhere((l) => l.isEmpty);
      await e.sendWalk(item);
      await gone;
      expect(walks.submits, hasLength(1));
    });

    test('a walk deleted while it is sent stays deleted', () async {
      walks.during = () => store.remove('w1');
      walks.refusals['w1'] = _network;
      final e = engine();
      await e.sendWalk(await seed('w1'));
      await e.runOnce(_uid);
      expect(store.folderOf('w1').existsSync(), isFalse);
      // A late "Gửi" does not bring it back either.
      final item = await seed('w2');
      await store.remove('w2');
      await e.sendWalk(item);
      expect(store.folderOf('w2').existsSync(), isFalse);
    });

    test('nothing is sent with the token of another account', () async {
      final e = engine();
      await e.sendWalk(await seed('w1', photo: true));
      for (final other in [const AuthUser(uid: 'b'), null]) {
        user = other;
        await e.runOnce(_uid);
        expect(files.calls, isEmpty);
        expect(walks.submits, isEmpty);
        expect((await stored('w1')).state, WalkItemState.queued);
      }
    });

    test('an account that changes during the upload stops the walk', () async {
      final e = engine();
      await e.sendWalk(await seed('w1', photo: true));
      files.afterStore = () => user = const AuthUser(uid: 'b');
      await e.runOnce(_uid);
      expect(files.storePosts, hasLength(1));
      expect(files.filesCompleted, isEmpty);
      expect(walks.submits, isEmpty);
    });
  });

  group('sending again', () {
    test('after a lost answer: the same bytes and key, one walk', () async {
      walks.refusals['w1'] = _network; // Thrown after the server stored it.
      final first = engine();
      await first.sendWalk(await seed('w1', photo: true));
      await first.runOnce(_uid);
      final waiting = await stored('w1');
      expect(waiting.state, WalkItemState.queued);
      expect(waiting.attempts, 1);
      final frozen = file('w1', 'body.json').readAsStringSync();

      // The app is started again; nothing is built from the item any more.
      store = WalkQueueStore(root);
      await store.put(waiting.copyWith(name: 'Tên khác'));
      walks.refusals.clear();
      t = t.add(const Duration(minutes: 1));
      final run = await engine().runOnce(_uid);

      expect((run as SyncDone).sent, 1);
      expect(walks.submits, hasLength(2));
      for (final s in walks.submits) {
        expect(jsonEncode(s.body), frozen);
        expect(s.clientId, 'w1');
      }
      expect(walks.page.items, hasLength(1));
      expect(files.fileKeys, hasLength(1));
      expect(store.folderOf('w1').existsSync(), isFalse);
    });

    test('an edited walk makes a new body under the same id and keeps its '
        'photo', () async {
      walks.refusals['w1'] = const ApiException(422, 'contact_leak', {
        'field': 'name',
      });
      final e = engine();
      await e.sendWalk(await seed('w1', photo: true));
      await e.runOnce(_uid);
      final fix = await stored('w1');
      expect(fix.state, WalkItemState.needsFix);
      expect(fix.lastError, const QueueError('contact_leak', field: 'name'));

      walks.refusals.clear();
      await e.sendWalk(fix.copyWith(name: 'Bờ kè đá'));
      expect((await stored('w1')).lastError, isNull);
      await e.runOnce(_uid);
      expect(walks.submits.map((s) => s.clientId), ['w1', 'w1']);
      expect(walks.submits.map((s) => s.body['name']), ['Bờ kè', 'Bờ kè đá']);
      expect(walks.submits.last.body['coverFileId'], 'file_w1-p0-0');
      expect(files.storePosts, hasLength(1));
      expect(store.folderOf('w1').existsSync(), isFalse);
    });

    test('a walk on its way cannot be edited', () async {
      final e = engine();
      final item = await seed('w1');
      await e.sendWalk(item);
      final queued = await stored('w1');
      await e.sendWalk(item.copyWith(name: 'Khác', trimHeadM: 100));
      expect(await stored('w1'), queued);
      expect((await store.track('w1'))!.lengthM, item.lengthM);
    });
  });

  group('refusals', () {
    for (final e in const [
      _network,
      ApiException(500, 'internal'),
      ApiException(503, 'unknown'),
      ApiException(429, 'resource_exhausted'),
      ApiException(409, 'conflict'),
      ApiException(200, ApiException.malformed),
    ]) {
      test('$e: waits longer each time and is sent again', () async {
        final once = await refused(e);
        expect(once.state, WalkItemState.queued);
        expect(once.attempts, 1);
        expect(once.nextAttemptAt, t.add(const Duration(seconds: 10)));
        t = once.nextAttemptAt;
        await engine().runOnce(_uid);
        final twice = await stored('w1');
        expect(twice.attempts, 2);
        expect(twice.nextAttemptAt, t.add(const Duration(seconds: 20)));
        walks.refusals.clear();
        t = twice.nextAttemptAt;
        await engine().runOnce(_uid);
        expect(await store.read('w1'), isNull);
      });
    }

    test('a conflict does not hold the walks behind it', () async {
      walks.refusals['w1'] = const ApiException(409, 'conflict');
      final e = engine();
      await e.sendWalk(await seed('w1', age: const Duration(hours: 1)));
      await e.sendWalk(await seed('w2'));
      final run = await e.runOnce(_uid);
      expect((run as SyncDone).sent, 1);
      expect((await store.list(_uid)).map((i) => i.clientId), ['w1']);
    });

    test('the daily limit waits for 00:05 tomorrow in Vietnam, others go '
        'on', () async {
      // 23:30 of the 27th in Vietnam.
      t = DateTime.utc(2026, 12, 27, 16, 30);
      walks.refusals['w1'] = _network;
      final e = engine();
      await e.sendWalk(await seed('w1', age: const Duration(hours: 1)));
      await e.runOnce(_uid);
      expect((await stored('w1')).attempts, 1);

      t = t.add(const Duration(minutes: 1));
      walks.refusals['w1'] = const ApiException(429, 'limit_exceeded');
      await e.sendWalk(await seed('w2'));
      await e.runOnce(_uid);
      final item = await stored('w1');
      expect(item.state, WalkItemState.queued);
      expect(item.attempts, 0);
      expect(item.nextAttemptAt, DateTime.utc(2026, 12, 27, 17, 5));
      expect(item.lastError, const QueueError('limit_exceeded'));
      expect(await store.read('w2'), isNull);

      // Still waiting: it does not hold a later one, and is not sent.
      final before = walks.submits.length;
      await e.sendWalk(await seed('w3'));
      await e.runOnce(_uid);
      expect(walks.submits.skip(before).map((s) => s.clientId), ['w3']);
    });

    test('401 pauses the queue until the account is back', () async {
      walks.refusals['w1'] = const ApiException(
        401,
        ApiException.unauthenticated,
      );
      final e = engine();
      await e.sendWalk(await seed('w1', age: const Duration(hours: 2)));
      await e.sendWalk(await seed('w2', age: const Duration(hours: 1)));
      await seed('w3');
      await e.runOnce(_uid);
      expect((await store.list(_uid)).map((i) => (i.clientId, i.state)), [
        ('w1', WalkItemState.pausedAuth),
        ('w2', WalkItemState.pausedAuth),
        ('w3', WalkItemState.candidate),
      ]);
      expect(walks.submits, hasLength(1));

      walks.refusals.clear();
      await e.resume(_uid);
      await e.runOnce(_uid);
      expect((await store.list(_uid)).map((i) => i.clientId), ['w3']);
    });

    for (final (e, field) in const [
      (ApiException(422, 'phone_required'), null),
      (
        ApiException(422, 'contact_leak', {'field': 'description'}),
        'description',
      ),
      (
        ApiException(400, 'invalid_argument', {'field': 'areaCode'}),
        'areaCode',
      ),
      (ApiException(403, 'not_eligible'), null),
      (ApiException(404, 'not_found'), null),
    ]) {
      test('$e: the user has to act', () async {
        final item = await refused(e);
        expect(item.state, WalkItemState.needsFix);
        expect(item.lastError, QueueError(e.code, field: field));
        t = t.add(const Duration(days: 1));
        await engine().runOnce(_uid);
        expect(walks.submits, hasLength(1));
      });
    }

    test('a missing photo or track does not block the next walk', () async {
      final e = engine();
      await e.sendWalk(
        await seed('w1', photo: true, age: const Duration(hours: 2)),
      );
      await e.sendWalk(await seed('w2', age: const Duration(hours: 1)));
      await e.sendWalk(await seed('w3'));
      file('w1', 'p0.jpg').deleteSync();
      file('w2', 'track.jsonl').deleteSync();
      final run = await e.runOnce(_uid);
      expect((run as SyncDone).sent, 1);
      expect((await store.list(_uid)).map((i) => (i.state, i.lastError)), [
        (
          WalkItemState.needsFix,
          const QueueError('photo_missing', field: 'photos.0'),
        ),
        (WalkItemState.needsFix, const QueueError('client_error')),
      ]);
    });
  });
}
