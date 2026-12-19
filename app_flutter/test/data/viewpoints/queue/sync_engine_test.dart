// test/data/viewpoints/queue/sync_engine_test.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_store.dart';
import 'package:photobooking/data/viewpoints/queue/sync_engine.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';

import '../../../support/fake_viewpoints_repository.dart';

const _uid = 'u-me';
const _network = ApiException(0, ApiException.network);
const _createCall = 'POST /v1/staff/spots/spot-1/viewpoints';

ViewpointFields _fields(DateTime at, {MapPoint? point}) => ViewpointFields(
  name: 'Góc lan can',
  point: point ?? const MapPoint(lat: 16.06, lng: 108.22),
  capturedAt: at,
  headingDeg: 270,
);

class _Killed implements Exception {}

/// Persists the first [allowed] writes, then dies like a killed app.
class _KillingStore extends ViewpointQueueStore {
  _KillingStore(super.root, this.allowed);
  int allowed;
  int writes = 0;

  void _tick() {
    if (writes++ >= allowed) throw _Killed();
  }

  @override
  Future<void> put(QueueItem item) async {
    _tick();
    await super.put(item);
  }

  @override
  Future<bool> update(QueueItem item) async {
    _tick();
    return super.update(item);
  }

  @override
  Future<void> remove(String clientId) async {
    _tick();
    await super.remove(clientId);
  }
}

/// An api whose store POST and create wait for the test.
class _GatedApi extends FakeStaffViewpointsRepository {
  _GatedApi({required super.now});
  Completer<void>? storeGate;
  Completer<void>? createGate;
  final reached = StreamController<String>.broadcast();

  @override
  Future<int> postToStore(FileTicket ticket, File jpeg) async {
    reached.add('store');
    await storeGate?.future;
    return super.postToStore(ticket, jpeg);
  }

  @override
  Future<StaffViewpoint> create(
    String spotId,
    ViewpointFields fields,
    List<PhotoRef> photos, {
    required String clientId,
  }) async {
    reached.add('create');
    await createGate?.future;
    return super.create(spotId, fields, photos, clientId: clientId);
  }
}

void main() {
  late Directory root;
  late ViewpointQueueStore store;
  late FakeStaffViewpointsRepository api;
  late DateTime t;

  setUp(() {
    root = Directory.systemTemp.createTempSync('vp_sync_');
    store = ViewpointQueueStore(root);
    t = DateTime.utc(2026, 12, 19, 8);
    api = FakeStaffViewpointsRepository(now: () => t);
  });

  tearDown(() {
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  ViewpointSyncEngine engine({
    ViewpointQueueStore? on,
    Stream<void>? resumes,
    Duration tick = const Duration(seconds: 30),
  }) => ViewpointSyncEngine(
    api: api,
    store: on ?? store,
    currentUser: () => const AuthUser(uid: _uid),
    now: () => t,
    random: () => 1,
    resumes: resumes ?? const Stream.empty(),
    tick: tick,
  );

  var srcSeq = 0;
  Future<QueueItem> enqueue(
    String clientId, {
    int photos = 3,
    bool submit = true,
    QueueKind kind = QueueKind.create,
    String? viewpointId,
    int? version,
    List<PhotoRef> kept = const [],
    QueueState state = QueueState.queued,
    QueueStep step = QueueStep.photos,
    Map<String, Object?>? frozenBody,
    Duration age = Duration.zero,
  }) async {
    final at = t.subtract(age);
    final item = QueueItem(
      clientId: clientId,
      ownerUid: _uid,
      kind: kind,
      spotId: 'spot-1',
      spotName: 'Cầu Rồng',
      viewpointId: viewpointId,
      version: version,
      fields: _fields(at),
      keptPhotos: kept,
      photos: [
        for (var n = 0; n < photos; n++)
          QueuedPhoto(
            n: n,
            fileName: 'p$n.jpg',
            sizeBytes: 3,
            headingDeg: 10 * n,
            capturedAt: at,
          ),
      ],
      submit: submit,
      frozenBody: frozenBody,
      step: step,
      state: state,
      nextAttemptAt: at,
      createdAt: at,
      updatedAt: at,
    );
    await store.enqueue(item, [
      for (var n = 0; n < photos; n++)
        File('${root.path}/src${srcSeq++}.jpg')..writeAsBytesSync([1, 2, 3]),
    ]);
    return item;
  }

  Future<QueueItem?> stored(String clientId) async =>
      (await store.list(_uid)).where((i) => i.clientId == clientId).firstOrNull;

  bool folderGone(String clientId) =>
      !Directory('${root.path}/viewpoint_queue/$clientId').existsSync();

  Iterable<String> writes() =>
      api.calls.where((c) => c != 'PUT /v1/me' && !c.startsWith('GET '));

  test('three photos then create then submit', () async {
    await enqueue('c1');
    final run = await engine().runOnce(_uid);

    expect(run, isA<SyncDone>().having((d) => d.sent, 'sent', 1));
    expect((run as SyncDone).pending, 0);
    expect(writes(), [
      for (var n = 0; n < 3; n++) ...[
        'POST /v1/files',
        'POST https://store.fake/up',
        'POST /v1/files/file_c1-p$n-0/complete',
      ],
      _createCall,
      'POST /v1/staff/viewpoints/vp_1/submit',
    ]);
    expect(folderGone('c1'), isTrue);
    final row = api.rows['vp_1']!;
    expect(row.status, ViewpointStatus.submitted);
    expect(row.photos.map((p) => p.fileId), [
      'file_c1-p0-0',
      'file_c1-p1-0',
      'file_c1-p2-0',
    ]);
    expect(row.photos.map((p) => p.headingDeg), [0, 10, 20]);
  });

  test('lost create reply: the replay adopts the stored row', () async {
    await enqueue('c1');
    api.failNext('create', _network, afterCommit: true);
    final e = engine();
    final first = await e.runOnce(_uid);
    expect((first as SyncDone).pending, 1);
    final waiting = (await stored('c1'))!;
    expect(waiting.step, QueueStep.create);
    expect(waiting.attempts, 1);
    expect(waiting.frozenBody, isNotNull);

    t = t.add(const Duration(minutes: 1));
    await e.runOnce(_uid);
    expect(api.rows, hasLength(1));
    final creates = api.requests.where((r) => r.call == _createCall).toList();
    expect(creates, hasLength(2));
    for (final c in creates) {
      expect(c.key, 'c1');
      expect(c.body!['clientId'], 'c1');
    }
    expect(creates[0].body, creates[1].body);
    expect(api.rows['vp_1']!.status, ViewpointStatus.submitted);
    expect(folderGone('c1'), isTrue);
  });

  test('two triggers at once run the queue once', () async {
    await enqueue('c1');
    final e = engine();
    final runs = await Future.wait([e.runOnce(_uid), e.runOnce(_uid)]);
    expect(runs.whereType<SyncBusy>(), hasLength(1));
    expect(runs.whereType<SyncDone>(), hasLength(1));
    expect(api.rows, hasLength(1));
    expect(api.fileKeys.toSet(), hasLength(api.fileKeys.length));
    expect(api.fileKeys, hasLength(3));
  });

  test('resumes after a kill at every persisted step', () async {
    // Count the writes of a whole run, then kill a fresh run after each one:
    // the server has committed the call whose result was not yet saved.
    await enqueue('probe');
    final probe = _KillingStore(root, 1 << 30);
    await engine(on: probe).runOnce(_uid);
    final total = probe.writes;
    expect(total, greaterThan(10));

    for (var k = 0; k < total; k++) {
      root.deleteSync(recursive: true);
      root.createSync();
      api = FakeStaffViewpointsRepository(now: () => t);
      store = ViewpointQueueStore(root);
      await enqueue('c1');

      final killing = _KillingStore(root, k);
      await expectLater(
        engine(on: killing).runOnce(_uid),
        throwsA(isA<_Killed>()),
        reason: 'kill after write $k',
      );
      final left = await stored('c1');
      final completed = {
        for (final p in left?.photos ?? const <QueuedPhoto>[])
          if (p.completed) p.fileId,
      };
      final postsBefore = api.storePosts.length;

      final run = await engine().runOnce(_uid);
      expect((run as SyncDone).pending, 0, reason: 'kill after write $k');
      expect(api.rows, hasLength(1), reason: 'kill after write $k');
      expect(api.createCount, 1, reason: 'kill after write $k');
      expect(
        api.rows.values.single.status,
        ViewpointStatus.submitted,
        reason: 'kill after write $k',
      );
      expect(api.rows.values.single.photos, hasLength(3));
      final postsAfter = api.storePosts.skip(postsBefore);
      expect(
        postsAfter.where(completed.contains),
        isEmpty,
        reason: 'kill after write $k re-uploaded a completed photo',
      );
      expect(folderGone('c1'), isTrue, reason: 'kill after write $k');
    }
  });

  test('a kill after the store POST completes without a second POST', () async {
    final item = await enqueue('c1', photos: 1);
    final ticket = await api.createPhotoFile(
      sizeBytes: 3,
      idempotencyKey: 'c1-p0-0',
    );
    await api.postToStore(ticket, store.photoFile(item, item.photos[0]));
    await store.put(
      item.copyWith(
        photos: [
          item.photos[0].copyWith(fileId: ticket.fileId, presignedAt: t),
        ],
      ),
    );
    api.calls.clear();
    await engine().runOnce(_uid);
    expect(writes().first, 'POST /v1/files/file_c1-p0-0/complete');
    expect(api.storePosts, ['file_c1-p0-0']);
    expect(api.rows.values.single.status, ViewpointStatus.submitted);
  });

  test('an expired presign creates a new file with attempt suffix', () async {
    final item = await enqueue('c1', photos: 1);
    final issued = t;
    final ticket = await api.createPhotoFile(
      sizeBytes: 3,
      idempotencyKey: 'c1-p0-0',
    );
    await store.put(
      item.copyWith(
        photos: [
          item.photos[0].copyWith(fileId: ticket.fileId, presignedAt: issued),
        ],
      ),
    );
    t = t.add(const Duration(minutes: 11));
    await engine().runOnce(_uid);
    expect(api.fileKeys.last, 'c1-p0-1');
    expect(api.fileKeys, isNot(contains('c1-p0-2')));
    expect(api.storePosts, ['file_c1-p0-1']);
    expect(api.rows.values.single.photos.single.fileId, 'file_c1-p0-1');
    expect(folderGone('c1'), isTrue);
  });

  test('a store 403 retries at once with the next attempt key', () async {
    await enqueue('c1', photos: 1);
    api.storeStatuses.add(403);
    await engine().runOnce(_uid);
    expect(api.fileKeys, ['c1-p0-0', 'c1-p0-1']);
    expect(api.storePosts, ['file_c1-p0-1']);
    expect(folderGone('c1'), isTrue);
  });

  test('a failed file is needsFix on that photo', () async {
    await enqueue('c1', photos: 2);
    api.failingFiles.add('file_c1-p1-0');
    await engine().runOnce(_uid);
    final item = (await stored('c1'))!;
    expect(item.state, QueueState.needsFix);
    expect(item.lastError, const QueueError('photo_failed', field: 'photos.1'));
    expect(api.calls.where((c) => c == _createCall), isEmpty);
  });

  test('two store 403 in a row back off instead of looping', () async {
    await enqueue('c1', photos: 2);
    api.storeStatuses.addAll([204, 403, 403]);
    await engine().runOnce(_uid);
    final item = (await stored('c1'))!;
    expect(item.state, QueueState.queued);
    expect(item.attempts, 1);
    expect(item.photos[0].completed, isTrue);
    expect(item.photos[1].completed, isFalse);
  });

  test('submit not_ready backs off and lets the next item run', () async {
    api.readyAfter = t.add(const Duration(minutes: 1));
    await enqueue('c1', photos: 1, age: const Duration(minutes: 2));
    await enqueue('c2', photos: 1, age: const Duration(minutes: 1));
    final e = engine();
    await e.runOnce(_uid);

    final one = (await stored('c1'))!;
    expect(one.step, QueueStep.submit);
    expect(one.notReadyCount, 1);
    expect(one.nextAttemptAt.isAfter(t), isTrue);
    expect(one.viewpointId, 'vp_1');
    final two = (await stored('c2'))!;
    expect(two.viewpointId, 'vp_2', reason: 'item 2 created during the wait');

    t = t.add(const Duration(seconds: 61));
    await e.runOnce(_uid);
    expect(folderGone('c1'), isTrue);
    expect(folderGone('c2'), isTrue);
    expect(api.calls.where((c) => c == _createCall), hasLength(2));
    expect(api.rows.values.map((r) => r.status), [
      ViewpointStatus.submitted,
      ViewpointStatus.submitted,
    ]);
  });

  test('create sends clientId in body and header', () async {
    await enqueue('c1');
    await engine().runOnce(_uid);
    final create = api.requests.singleWhere((r) => r.call == _createCall);
    expect(create.key, 'c1');
    expect(create.body!['clientId'], 'c1');
    expect(create.body!['source'], 'app');
  });

  test(
    'no request body contains elevationM, groundElevationM or pinnedRank',
    () async {
      // A row the creator owns with a pinned rank set by an admin.
      final made = await api.create('spot-1', _fields(t), [
        PhotoRef(fileId: 'f-old', capturedAt: t),
      ], clientId: 'web-1');
      api.seed(_withPinnedRank(made, 1));
      await enqueue('c1');
      await enqueue(
        'c2',
        photos: 0,
        kind: QueueKind.edit,
        viewpointId: made.id,
        version: made.version,
        kept: [PhotoRef(fileId: 'f-old', capturedAt: t)],
        submit: false,
      );
      await engine().runOnce(_uid);
      for (final r in api.requests) {
        final body = r.body ?? const {};
        expect(body.containsKey('elevationM'), isFalse, reason: r.call);
        expect(body.containsKey('groundElevationM'), isFalse, reason: r.call);
        expect(body.containsKey('pinnedRank'), isFalse, reason: r.call);
      }
      expect(folderGone('c2'), isTrue);
      expect(api.rows[made.id]!.pinnedRank, 1);
      expect(api.rows[made.id]!.version, made.version + 1);
    },
  );

  test('outside_spot → needsFix with field point; an edit re-freezes the body '
      'and reuses clientId', () async {
    await enqueue('c1');
    api.failNext(
      'create',
      const ApiException(422, 'outside_spot', {'field': 'point'}),
    );
    final e = engine();
    await e.runOnce(_uid);
    final bad = (await stored('c1'))!;
    expect(bad.state, QueueState.needsFix);
    expect(bad.lastError, const QueueError('outside_spot', field: 'point'));
    expect(bad.frozenBody, isNotNull);

    // Later runs leave it alone.
    await e.runOnce(_uid);
    expect(api.calls.where((c) => c == _createCall), hasLength(1));

    const moved = MapPoint(lat: 16.061, lng: 108.221);
    await store.put(
      bad.copyWith(
        fields: _fields(t, point: moved),
        clearFrozenBody: true,
        step: QueueStep.photos,
        state: QueueState.queued,
        attempts: 0,
        nextAttemptAt: t,
        clearLastError: true,
        updatedAt: t,
      ),
    );
    await e.runOnce(_uid);
    expect(api.calls.where((c) => c == _createCall), hasLength(2));
    final resent = api.requests.lastWhere((r) => r.call == _createCall);
    expect(resent.key, 'c1');
    expect(resent.body!['clientId'], 'c1');
    expect(resent.body!['point'], {'lat': 16.061, 'lng': 108.221});
    expect(api.rows.values.single.point, moved);
    expect(folderGone('c1'), isTrue);
  });

  test('401 pauses every item as auth; resume(uid) completes without repeating '
      'a committed call', () async {
    await enqueue('c1', age: const Duration(minutes: 2));
    await enqueue('c2', age: const Duration(minutes: 1));
    api.failNext('submit', const ApiException(401, 'unauthenticated'));
    final e = engine();
    await e.runOnce(_uid);
    for (final i in await store.list(_uid)) {
      expect(i.state, QueueState.pausedAuth, reason: i.clientId);
    }
    final paused = await e.status(_uid).first;
    expect(paused.pause, QueuePause.auth);

    await e.runOnce(_uid);
    expect(api.calls.where((c) => c.endsWith('/submit')), hasLength(1));

    await e.resume(_uid);
    await e.runOnce(_uid);
    expect(await store.list(_uid), isEmpty);
    expect(api.calls.where((c) => c == _createCall), hasLength(2));
    expect(api.storePosts, hasLength(6));
    expect(api.fileKeys.toSet(), hasLength(6));
  });

  test('mfa_required pauses as mfa', () async {
    await enqueue('c1');
    api.failNext('createPhotoFile', const ApiException(403, 'mfa_required'));
    final e = engine();
    await e.runOnce(_uid);
    expect((await stored('c1'))!.state, QueueState.pausedMfa);
    expect((await e.status(_uid).first).pause, QueuePause.mfa);
    await e.resume(_uid);
    await e.runOnce(_uid);
    expect(folderGone('c1'), isTrue);
  });

  test('staff_forbidden pauses the queue as forbidden', () async {
    await enqueue('c1');
    await enqueue('c2');
    api.failNext('createPhotoFile', const ApiException(403, 'staff_forbidden'));
    final e = engine();
    await e.runOnce(_uid);
    for (final i in await store.list(_uid)) {
      expect(i.state, QueueState.pausedForbidden);
    }
    expect((await e.status(_uid).first).pause, QueuePause.forbidden);
    // The role is back (resume follows a role refresh): the queue runs.
    await e.resume(_uid);
    await e.runOnce(_uid);
    expect(await store.list(_uid), isEmpty);
  });

  test('staff_forbidden again after resume pauses once more', () async {
    await enqueue('c1');
    api.failNext('createPhotoFile', const ApiException(403, 'staff_forbidden'));
    final e = engine();
    await e.runOnce(_uid);
    api.failNext('createPhotoFile', const ApiException(403, 'staff_forbidden'));
    await e.resume(_uid);
    await e.runOnce(_uid);
    expect((await stored('c1'))!.state, QueueState.pausedForbidden);
  });

  test('a corrupt item becomes needsFix client_error and the next one '
      'still runs', () async {
    final bad = await enqueue('c1', age: const Duration(minutes: 2));
    await store.put(
      bad.copyWith(step: QueueStep.create, frozenBody: {'photos': 'oops'}),
    );
    await enqueue('c2');
    final e = engine();
    final run = await e.runOnce(_uid) as SyncDone;
    final one = (await stored('c1'))!;
    expect(one.state, QueueState.needsFix);
    expect(one.lastError!.code, 'client_error');
    expect(run.sent, 1);
    expect(await stored('c2'), isNull);
  });

  test('items go oldest first and item 2 waits while item 1 is in network '
      'backoff', () async {
    await enqueue('c2', age: const Duration(minutes: 1));
    await enqueue('c1', age: const Duration(minutes: 2));
    api.failNext('createPhotoFile', _network);
    final e = engine();
    await e.runOnce(_uid);
    final one = (await stored('c1'))!;
    expect(one.attempts, 1);
    // random 1 → 5 s × 2^1.
    expect(one.nextAttemptAt, t.add(const Duration(seconds: 10)));
    final calls = api.calls.length;

    await e.runOnce(_uid);
    expect(api.calls.length, calls, reason: 'item 2 waits');
    expect((await stored('c2'))!.photos.first.fileId, isNull);

    t = t.add(const Duration(seconds: 11));
    await e.runOnce(_uid);
    expect(await store.list(_uid), isEmpty);
    expect(api.rows['vp_1']!.clientId, 'c1');
    expect(api.rows['vp_2']!.clientId, 'c2');
  });

  test('ensureProfile runs once before the first file', () async {
    await enqueue('c1');
    final e = engine();
    await e.runOnce(_uid);
    expect(api.calls.first, 'PUT /v1/me');
    await enqueue('c2');
    await e.runOnce(_uid);
    expect(api.calls.where((c) => c == 'PUT /v1/me'), hasLength(1));
  });

  test('when ensureProfile fails no file is created', () async {
    await enqueue('c1');
    api.failNext('ensureProfile', _network);
    final e = engine();
    await e.runOnce(_uid);
    expect(api.calls, ['PUT /v1/me']);
    expect((await stored('c1'))!.attempts, 1);
    t = t.add(const Duration(minutes: 1));
    await e.runOnce(_uid);
    expect(api.calls.where((c) => c == 'PUT /v1/me'), hasLength(2));
    expect(folderGone('c1'), isTrue);
  });

  test('a localOnly item is never sent', () async {
    await enqueue('c1', state: QueueState.localOnly);
    final run = await engine().runOnce(_uid);
    expect(api.calls, isEmpty);
    expect((run as SyncDone).sent, 0);
    expect((await stored('c1'))!.state, QueueState.localOnly);
  });

  test(
    'an edit item PATCHes with version and kept photos then submits',
    () async {
      final made = await api.create('spot-1', _fields(t), [
        PhotoRef(fileId: 'f-old', capturedAt: t),
      ], clientId: 'web-1');
      await enqueue(
        'c1',
        photos: 1,
        kind: QueueKind.edit,
        viewpointId: made.id,
        version: made.version,
        kept: [PhotoRef(fileId: 'f-old', capturedAt: t)],
      );
      api.calls.clear();
      await engine().runOnce(_uid);
      expect(writes(), [
        'POST /v1/files',
        'POST https://store.fake/up',
        'POST /v1/files/file_c1-p0-0/complete',
        'PATCH /v1/staff/viewpoints/${made.id}',
        'POST /v1/staff/viewpoints/${made.id}/submit',
      ]);
      final patch = api.requests.singleWhere((r) => r.call.startsWith('PATCH'));
      expect(patch.body!['version'], made.version);
      expect(
        (patch.body!['photos']! as List).map((p) => (p as Map)['fileId']),
        ['f-old', 'file_c1-p0-0'],
      );
      expect(api.rows[made.id]!.status, ViewpointStatus.submitted);
      expect(folderGone('c1'), isTrue);
    },
  );

  test('edit 409 conflict → needsFix conflict', () async {
    final made = await api.create('spot-1', _fields(t), [
      PhotoRef(fileId: 'f-old', capturedAt: t),
    ], clientId: 'web-1');
    await enqueue(
      'c1',
      photos: 0,
      kind: QueueKind.edit,
      viewpointId: made.id,
      version: made.version - 1,
      kept: [PhotoRef(fileId: 'f-old', capturedAt: t)],
    );
    await engine().runOnce(_uid);
    final item = (await stored('c1'))!;
    expect(item.state, QueueState.needsFix);
    expect(item.lastError?.code, 'conflict');
  });

  test('a submit 409 on an already submitted row finishes the item', () async {
    final item = await enqueue('c1', photos: 1);
    await engine().runOnce(_uid);
    expect(folderGone('c1'), isTrue);
    // Same item again, persisted as if killed just before `done` was saved.
    await store.enqueue(
      item.copyWith(
        step: QueueStep.submit,
        viewpointId: 'vp_1',
        version: 1,
        photos: [item.photos[0].copyWith(completed: true, fileId: 'x')],
      ),
      [
        File('${root.path}/again.jpg')..writeAsBytesSync([1]),
      ],
    );
    await engine().runOnce(_uid);
    expect(folderGone('c1'), isTrue);
    expect(api.calls.where((c) => c.startsWith('GET /v1/staff/spots')), [
      'GET /v1/staff/spots/spot-1/viewpoints',
    ]);
  });

  test('status counts pending and needsFix items', () async {
    await enqueue('c1');
    await enqueue('c2', state: QueueState.localOnly);
    final e = engine();
    final s = await e.status(_uid).first;
    expect(s.pending, 1);
    expect(s.needsFix, 0);
    expect(s.running, isFalse);
    expect(s.pause, isNull);
  });

  test('start runs on resume and on poke, stop ends it', () async {
    final resumes = StreamController<void>.broadcast();
    final e = engine(
      resumes: resumes.stream,
      tick: const Duration(milliseconds: 20),
    );
    Future<void> until(bool Function() done) async {
      for (var i = 0; i < 200 && !done(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    }

    e.start(_uid);
    await enqueue('c1', photos: 1);
    e.poke();
    await until(() => folderGone('c1'));
    expect(folderGone('c1'), isTrue);

    await enqueue('c2', photos: 1);
    resumes.add(null);
    await until(() => folderGone('c2'));
    expect(folderGone('c2'), isTrue);

    e.stop();
    await enqueue('c3', photos: 1);
    e.poke();
    resumes.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(folderGone('c3'), isFalse);
    await resumes.close();
  });

  test('the timer sends an item once its backoff is over', () async {
    final e = engine(tick: const Duration(milliseconds: 20));
    await enqueue('c1', photos: 1);
    api.failNext('createPhotoFile', _network);
    e.start(_uid);
    for (var i = 0; i < 200 && api.calls.length < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(folderGone('c1'), isFalse);
    t = t.add(const Duration(minutes: 1));
    for (var i = 0; i < 200 && !folderGone('c1'); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    e.stop();
    expect(folderGone('c1'), isTrue);
  });

  group('deleted while it is being sent', () {
    late _GatedApi gated;
    setUp(() => gated = _GatedApi(now: () => t));

    test('during a slow store POST the item stays gone and nothing else is '
        'sent', () async {
      api = gated;
      gated.storeGate = Completer<void>();
      await enqueue('c1', photos: 1);
      final reached = gated.reached.stream.firstWhere((r) => r == 'store');
      final run = engine().runOnce(_uid);
      await reached;
      await store.remove('c1');
      gated.storeGate!.complete();
      await run;

      expect(folderGone('c1'), isTrue);
      expect(await store.list(_uid), isEmpty);
      expect(gated.calls.where((c) => c == _createCall), isEmpty);
      expect(gated.calls.where((c) => c.endsWith('/submit')), isEmpty);
    });

    test('during a pending create no submit follows and the item stays '
        'gone', () async {
      api = gated;
      gated.createGate = Completer<void>();
      await enqueue('c1', photos: 1);
      final reached = gated.reached.stream.firstWhere((r) => r == 'create');
      final run = engine().runOnce(_uid);
      await reached;
      await store.remove('c1');
      gated.createGate!.complete();
      final done = await run;

      expect(folderGone('c1'), isTrue);
      expect(gated.calls.where((c) => c.endsWith('/submit')), isEmpty);
      expect((done as SyncDone).sent, 0);
    });

    for (final atCreate in [false, true]) {
      test('an item deleted before its turn in the same pass gets no '
          '${atCreate ? 'create' : 'submit'} call', () async {
        api = gated;
        gated.storeGate = Completer<void>();
        await enqueue('c1', photos: 1, age: const Duration(minutes: 2));
        await enqueue(
          'c2',
          photos: 0,
          age: const Duration(minutes: 1),
          step: atCreate ? QueueStep.create : QueueStep.submit,
          viewpointId: atCreate ? null : 'vp_x',
          version: atCreate ? null : 1,
          frozenBody: atCreate
              ? createViewpointBody(_fields(t), const [], clientId: 'c2')
              : null,
        );
        final reached = gated.reached.stream.firstWhere((r) => r == 'store');
        final run = engine().runOnce(_uid);
        await reached;
        await store.remove('c2');
        gated.storeGate!.complete();
        await run;

        expect(folderGone('c2'), isTrue);
        final other = atCreate
            ? _createCall
            : 'POST /v1/staff/viewpoints/vp_x/submit';
        expect(
          gated.calls.where((c) => c == other),
          atCreate ? hasLength(1) : isEmpty,
        );
        // The create of c1 is the only one when c2 was deleted.
        expect(gated.createCount, atCreate ? 1 : 1);
      });
    }

    test('update writes nothing for an item that is not on disk', () async {
      final item = await enqueue('c1', photos: 1);
      await store.remove('c1');
      expect(await store.update(item), isFalse);
      expect(folderGone('c1'), isTrue);
    });
  });
}

StaffViewpoint _withPinnedRank(StaffViewpoint r, int rank) => StaffViewpoint(
  id: r.id,
  spotId: r.spotId,
  name: r.name,
  pinnedRank: rank,
  point: r.point,
  headingDeg: r.headingDeg,
  status: r.status,
  source: r.source,
  clientId: r.clientId,
  createdBy: r.createdBy,
  capturedAt: r.capturedAt,
  version: r.version,
  createdAt: r.createdAt,
  updatedAt: r.updatedAt,
  photos: r.photos,
);
