// lib/features/spot_walks/walk_collector.dart
import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/offline_queue/folder_queue_store.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/track/walk_detect.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';
import 'package:photobooking/data/spot_walks/track/walk_track_file.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint_cache.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

/// A fix worse than this says nothing about the way walked.
const _maxAccuracyM = 100.0;

/// A fix older than this when it arrives is the phone's last known place, not
/// a step of this walk.
const _staleFix = Duration(minutes: 5);

/// Someone standing still keeps a point this often. Without it a stop for a
/// photo is a [walkSilence] and cuts the walk in two.
const _standingEvery = Duration(seconds: 40);

const _sessionFile = 'session.jsonl';
const _metaFile = 'session.json';
const _trackFile = 'track.jsonl';

/// What an open map tells the collector. Calls never throw.
abstract interface class WalkFeed {
  void add(LocationFix fix);

  /// The map stopped reading fixes for a while (the app is in the
  /// background).
  void pause();

  /// The map is gone. Completes when the walk was looked at, which may ask
  /// the server; a screen does not wait for it.
  Future<void> close();
}

final walkCollectorProvider = NotifierProvider<WalkCollector, bool>(
  WalkCollector.new,
);

/// The walk to ask the user about, each time closing a map leaves one.
final walkSessionFinishedProvider = StreamProvider<WalkItem>(
  (ref) => ref.watch(walkCollectorProvider.notifier).finished,
);

/// Keeps the walk a user makes while a map is open, from the fixes that map
/// reads anyway: it never asks for a position itself. When the last map of a
/// session closes, at most one stretch of walking stays on the phone for the
/// user to send, and the rest is deleted.
///
/// The state says whether a walk is being kept. It follows in a microtask, so
/// a screen may open and close feeds while it is being built or disposed.
class WalkCollector extends Notifier<bool> {
  final _sessions = <String, _Session>{};

  /// Folders a session or a lookup is working on; the cleanup skips them.
  final _busy = <String>{};

  /// Per uid: how often its walks were dropped. Work that started before a
  /// drop must not save anything after it.
  final _drops = <String, int>{};
  final _finished = StreamController<WalkItem>.broadcast();
  ProviderSubscription<String?>? _watch;
  Future<void> _tail = Future.value();
  Future<void>? _resolving;

  /// Sessions that ended and are being looked at or deleted.
  final _ending = <Future<void>>{};

  /// The walks waiting for the user, as sessions end.
  Stream<WalkItem> get finished => _finished.stream;

  /// Completes when what was asked so far is on the disk.
  @visibleForTesting
  Future<void> get idle => Future.wait([
    for (final s in _sessions.values) ...[s.work, s.done],
    ..._ending,
  ]);

  @override
  bool build() {
    ref.onDispose(() {
      _watch?.close();
      _finished.close();
    });
    return false;
  }

  FolderQueueStore<WalkItem> get _store => ref.read(walkStoreProvider);

  DateTime get _now => ref.read(clockProvider)();

  /// Feeds of one [session] share a walk; it ends when the last one closes.
  /// [target] is the spot the map is about.
  WalkFeed open(String session, WalkSource source, {Spot? target}) {
    final uid = ref.read(_collectUidProvider);
    if (uid == null) return const _NoFeed();
    var s = _sessions[session];
    if (s != null && s.uid != uid) {
      _discard(s);
      s = null;
    }
    // A walk that reached its limit starts over with a map opened again.
    if (s == null || s.over) {
      s = _sessions[session] = _Session(session, uid, source);
    }
    _describe(s, source, target);
    final feed = _Feed(this, s, source);
    s.feeds.add(feed);
    // Not `ref.listen`: that pauses while nobody watches this provider.
    _watch ??= ref.container.listen(_collectUidProvider, (_, now) {
      for (final s in [..._sessions.values]) {
        if (s.uid != now) _discard(s);
      }
    });
    _publish();
    return feed;
  }

  /// A map joined [s]: it may be a more important one, or know the spot.
  void _describe(_Session s, WalkSource source, Spot? target) {
    final before = (s.source, s.target);
    if (source.index < s.source.index) s.source = source;
    if (target != null) s.target ??= _Target.of(target);
    final id = s.id;
    if (id == null || before == (s.source, s.target)) return;
    final folder = _store.folderOf(id);
    final meta = s.meta;
    _write(s, () => meta.write(folder));
  }

  /// Cleans up what an earlier run left: a walk cut off by the app being
  /// killed is looked at as if its map had closed, and never continued; walks
  /// nobody sent are deleted when they are too old. Does nothing until the
  /// signed-in user is known.
  Future<void> recover() async {
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final store = _store;
    final now = _now;
    for (final item in await store.listAll()) {
      if (item.state.isUnsent &&
          now.difference(item.createdAt) > walkCandidateKeep &&
          !_busy.contains(item.clientId)) {
        await _remove(store, item.clientId);
      }
    }
    for (final id in await _folders(store)) {
      if (!ref.mounted) return;
      if (_busy.contains(id)) continue;
      final folder = store.folderOf(id);
      if (await store.read(id) != null) {
        // Killed between saving the walk and deleting its session.
        await _deleteSessionFiles(folder);
        continue;
      }
      final meta = await _Meta.read(folder);
      if (!ref.mounted) return;
      if (_busy.contains(id)) continue;
      if (meta == null || meta.uid != uid) {
        await _remove(store, id);
      } else {
        _busy.add(id);
        await _settle(id, meta, _drops[uid] ?? 0);
      }
    }
  }

  /// Asks again about the walks whose spot nobody could tell.
  Future<void> resolvePending() => _resolving ??= _resolvePending()
      .catchError((Object _) {})
      .whenComplete(() => _resolving = null);

  Future<void> _resolvePending() async {
    final uid = ref.read(_collectUidProvider);
    if (uid == null) return;
    final drops = _drops[uid] ?? 0;
    final store = _store;
    for (final item in await store.list(uid)) {
      if (!ref.mounted) return;
      if (item.state != WalkItemState.unresolved) continue;
      if (!_busy.add(item.clientId)) continue;
      try {
        final track = await WalkTrackFile.read(
          File('${store.folderOf(item.clientId).path}/$_trackFile'),
        );
        final found = track == null
            ? null
            : await _lookUp(track, () => _stale(uid, drops));
        if (found?.state == WalkItemState.unresolved) continue;
        await _locked(() async {
          if (!ref.mounted) return;
          // The user may have deleted it meanwhile.
          if (await store.read(item.clientId) == null) return;
          if (found == null || _stale(uid, drops)) {
            await store.remove(item.clientId);
          } else {
            await _save(store, item, found);
          }
        });
      } on Object {
        continue; // Asked again next time.
      } finally {
        _busy.remove(item.clientId);
      }
    }
  }

  /// Deletes the walks of [uid] nobody sent, the one being made included;
  /// with [everything], also those waiting to be sent.
  Future<void> drop(String uid, {required bool everything}) async {
    _drops[uid] = (_drops[uid] ?? 0) + 1;
    final store = _store;
    final ending = [
      for (final s in [..._sessions.values])
        if (s.uid == uid) _discard(s),
    ];
    await Future.wait(ending);
    await _locked(() async {
      for (final id in await _folders(store)) {
        final item = await store.read(id);
        if (item == null) {
          final meta = await _Meta.read(store.folderOf(id));
          if (meta?.uid == uid) await _remove(store, id);
        } else if (item.ownerUid == uid &&
            (everything || item.state.isUnsent)) {
          await store.remove(id);
        }
      }
    });
  }

  // ---- the walk being made ------------------------------------------------

  void _add(_Feed feed, LocationFix fix) {
    final s = feed.session;
    if (feed.closed || s.over || !ref.mounted) return;
    // Read here, not only listened to: the switch, or a sign-out, stops the
    // very next fix.
    if (ref.read(_collectUidProvider) != s.uid) {
      _discard(s);
      return;
    }
    if (!identical(s.active, feed)) return;
    // Written so that NaN is refused too.
    if (!(fix.accuracyM >= 0 && fix.accuracyM <= _maxAccuracyM) ||
        !fix.lat.isFinite ||
        !fix.lng.isFinite) {
      return;
    }
    final now = _now;
    final at = fix.at ?? now;
    if (now.difference(at) > _staleFix) return;

    final last = s.last;
    final startedAt = s.startedAt ?? at;
    final ms = at.difference(startedAt).inMilliseconds;
    final t = last != null && ms < last.t ? last.t : ms;
    if (t > walkMaxDuration.inMilliseconds) {
      _end(s);
      return;
    }
    final point = WalkPoint(
      lat: fix.lat,
      lng: fix.lng,
      acc: fix.accuracyM,
      t: t,
      mock: fix.mocked,
    );
    if (last != null &&
        distanceM(last.at, point.at) < walkMinStepM &&
        t - last.t < _standingEvery.inMilliseconds) {
      return;
    }
    if (last == null) {
      s.startedAt = at;
      _begin(s, at);
    }
    s.last = point;
    s.count++;
    _write(s, () => s.file!.append(point));
    if (s.count >= walkMaxPoints || t == walkMaxDuration.inMilliseconds) {
      _end(s);
    }
  }

  void _pause(_Feed feed) {
    final s = feed.session;
    if (feed.closed || s.over || s.last == null) return;
    if (!identical(s.active, feed)) return;
    _write(s, () async {
      await s.file!.markBreak();
      await s.file!.flush();
    });
  }

  Future<void> _close(_Feed feed) async {
    final s = feed.session;
    if (!feed.closed) {
      feed.closed = true;
      s.feeds.remove(feed);
      if (s.feeds.isEmpty) {
        if (!ref.mounted) {
          // The app is going away: the next run's recover looks at it.
          s.over = true;
          await s.work;
          await s.file?.close();
          return;
        }
        if (identical(_sessions[s.key], s)) _sessions.remove(s.key);
        _end(s);
      }
    }
    if (s.feeds.isEmpty) await s.done;
  }

  /// Makes the session's folder with its first point, so a map opened for a
  /// moment leaves nothing.
  void _begin(_Session s, DateTime startedAt) {
    final id = s.id = newUlid(now: _now);
    _busy.add(id);
    final folder = _store.folderOf(id);
    s.file = WalkTrackFile(
      File('${folder.path}/$_sessionFile'),
      now: ref.read(clockProvider),
    );
    final meta = s.meta;
    _write(s, () async {
      await folder.create(recursive: true);
      await meta.write(folder);
      await s.file!.begin(startedAt);
    });
  }

  /// Runs [body] after the writes before it. A disk that refuses ends the
  /// walk; the map does not notice.
  void _write(_Session s, Future<void> Function() body) {
    s.writes.add(body);
    if (!s.writing) s.work = _drain(s);
  }

  Future<void> _drain(_Session s) async {
    s.writing = true;
    while (s.writes.isNotEmpty) {
      try {
        await s.writes.removeFirst()();
      } on Object {
        s.writes.clear();
        if (ref.mounted) _end(s);
      }
    }
    s.writing = false;
  }

  /// Stops keeping the walk and looks at what there is.
  void _end(_Session s) {
    if (s.over) return;
    if (ref.read(_collectUidProvider) != s.uid) {
      _discard(s);
      return;
    }
    s.over = true;
    _publish();
    final id = s.id;
    if (id == null) return;
    final drops = _drops[s.uid] ?? 0;
    final meta = s.meta;
    _finish(s, () async {
      try {
        await s.file!.close();
      } on Object {
        // What reached the disk is still worth a look.
      }
      final item = await _settle(id, meta, drops);
      if (item != null &&
          item.state == WalkItemState.candidate &&
          !_finished.isClosed) {
        _finished.add(item);
      }
    });
  }

  /// Stops keeping the walk and deletes it.
  Future<void> _discard(_Session s) {
    if (identical(_sessions[s.key], s)) _sessions.remove(s.key);
    // Over already: what looks at it checks for itself before saving.
    if (s.over) return s.done;
    s.over = true;
    _publish();
    final id = s.id;
    if (id == null) return s.done;
    final store = _store;
    return _finish(s, () async {
      try {
        await s.file!.close();
      } on Object {
        // It is deleted anyway.
      }
      await _remove(store, id);
      _busy.remove(id);
    });
  }

  /// Runs [body] after the last write of [s].
  Future<void> _finish(_Session s, Future<void> Function() body) {
    final done = s.done = s.work.then((_) => body());
    _ending.add(done);
    return done.whenComplete(() => _ending.remove(done));
  }

  void _publish() => scheduleMicrotask(() {
    if (!ref.mounted) return;
    if (_sessions.isEmpty) {
      _watch?.close();
      _watch = null;
    }
    state = _sessions.values.any((s) => !s.over);
  });

  // ---- what stays of a walk -----------------------------------------------

  /// Whether work begun for [uid] must not save anything any more.
  bool _stale(String uid, int drops) =>
      !ref.mounted ||
      (_drops[uid] ?? 0) != drops ||
      ref.read(_collectUidProvider) != uid;

  /// Turns the session in folder [id] into a walk for the user to send, or
  /// deletes it. Never throws.
  Future<WalkItem?> _settle(String id, _Meta meta, int drops) async {
    if (!ref.mounted) return null;
    final store = _store;
    final folder = store.folderOf(id);
    bool stale() => _stale(meta.uid, drops);
    try {
      final track = stale()
          ? null
          : await WalkTrackFile.read(File('${folder.path}/$_sessionFile'));
      final found = track == null ? null : await _look(track, meta, stale);
      return await _locked(() async {
        // The app is going away: the next run looks at the session again.
        if (!ref.mounted) return null;
        if (found == null || stale()) {
          await store.remove(id);
          return null;
        }
        final now = _now;
        return _save(
          store,
          WalkItem(
            clientId: id,
            ownerUid: meta.uid,
            createdAt: now,
            nextAttemptAt: now,
            kind: found.kind,
            state: found.state,
            lengthM: found.track.lengthM,
            source: meta.source,
          ),
          found,
        );
      });
    } on Object {
      if (ref.mounted) await _remove(store, id);
      return null;
    } finally {
      _busy.remove(id);
    }
  }

  Future<_Found?> _look(
    WalkTrack track,
    _Meta meta,
    bool Function() stale,
  ) async {
    final target = meta.target;
    final zone = target == null ? null : await _zoneOf(target);
    if (target != null && target.walkNeeded) {
      final walk = fillCandidate(track, zone!);
      return walk == null ? null : _Found.fill(walk, target);
    }
    final walk = newSpotCandidate(track, exclude: zone);
    return walk == null ? null : _lookUp(walk, stale);
  }

  /// Asks the server which spot [walk] is at. Null: nothing to add there.
  Future<_Found?> _lookUp(WalkTrack walk, bool Function() stale) async {
    if (stale()) return null;
    final spots = ref.read(spotRepositoryProvider);
    final walks = ref.read(spotWalksRepositoryProvider);
    try {
      final hits = await walks.lookup(
        GeoBounds.of(walk.points.map((p) => p.at)).center,
      );
      if (hits.isEmpty) return _Found.newSpot(walk);
      final hit = hits.where((h) => h.walkNeeded).firstOrNull;
      if (hit == null || stale()) return null;
      final spot = await spots.spot(hit.spotId);
      if (spot == null || stale()) return null;
      final target = _Target.of(spot);
      final part = fillCandidate(walk, await _zoneOf(target));
      return part == null ? null : _Found.fill(part, target);
    } on Exception {
      return _Found.unresolved(walk);
    }
  }

  /// The borders come from the copy S29.07 left on disk: no network.
  Future<WalkZone> _zoneOf(_Target target) async {
    final cache = ViewpointDiskCache(ref.read(appSupportDirProvider));
    return WalkZone(
      center: MapPoint(lat: target.lat, lng: target.lng),
      radiusM: target.radiusM,
      borders: (await cache.read(target.id))?.borders ?? const [],
    );
  }

  /// Keeps [found] as [base] with its track, or deletes it when the user has
  /// a better or a sent walk for the same spot. Call it inside [_locked].
  Future<WalkItem?> _save(
    FolderQueueStore<WalkItem> store,
    WalkItem base,
    _Found found,
  ) async {
    final item = base.copyWith(
      kind: found.kind,
      state: found.state,
      lengthM: found.track.lengthM,
      targetSpotId: found.target?.id,
      targetSpotName: found.target?.name,
      targetNeedsPhoto: found.target?.needsPhoto ?? false,
    );
    final shorter = <String>[];
    if (item.targetSpotId != null) {
      for (final other in await store.list(item.ownerUid)) {
        if (other.clientId == item.clientId ||
            other.targetSpotId != item.targetSpotId) {
          continue;
        }
        if (!other.state.isUnsent || other.lengthM >= item.lengthM) {
          await store.remove(item.clientId);
          return null;
        }
        shorter.add(other.clientId);
      }
    }
    final folder = store.folderOf(item.clientId);
    // This order survives a kill: until item.json is there the session is
    // looked at again, and after it only the session files are left over.
    await WalkTrackFile(File('${folder.path}/$_trackFile'))
        .replace(found.track);
    await store.put(item);
    await _deleteSessionFiles(folder);
    for (final id in shorter) {
      await store.remove(id);
    }
    return item;
  }

  Future<List<String>> _folders(FolderQueueStore<WalkItem> store) async {
    final root = store.folderOf('_').parent;
    if (!root.existsSync()) return const [];
    return [
      await for (final entry in root.list())
        if (entry is Directory)
          entry.uri.pathSegments.lastWhere((s) => s.isNotEmpty),
    ];
  }

  /// What cannot be deleted now is tried again by the next [recover]; the
  /// saved walk does not depend on it.
  static Future<void> _deleteSessionFiles(Directory folder) async {
    for (final name in const [_sessionFile, _metaFile, '$_metaFile.tmp']) {
      try {
        final file = File('${folder.path}/$name');
        if (file.existsSync()) await file.delete();
      } on FileSystemException {
        continue;
      }
    }
  }

  /// Deletes a folder; one the disk will not give up is tried again by the
  /// next [recover].
  static Future<void> _remove(
    FolderQueueStore<WalkItem> store,
    String id,
  ) async {
    try {
      await store.remove(id);
    } on FileSystemException {
      return;
    }
  }

  /// One at a time, so a [drop] and a save never interleave.
  Future<R> _locked<R>(Future<R> Function() body) {
    final run = _tail.then((_) => body());
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }
}

/// The uid whose walks may be kept now; null when none may.
final _collectUidProvider = Provider<String?>(
  (ref) => ref.watch(walkCollectAllowedProvider)
      ? ref.watch(authStateProvider).value?.uid
      : null,
);

class _NoFeed implements WalkFeed {
  const _NoFeed();

  @override
  void add(LocationFix fix) {}

  @override
  void pause() {}

  @override
  Future<void> close() async {}
}

class _Feed implements WalkFeed {
  _Feed(this._collector, this.session, this.source);

  final WalkCollector _collector;
  final _Session session;
  final WalkSource source;
  bool closed = false;

  @override
  void add(LocationFix fix) => _collector._add(this, fix);

  @override
  void pause() => _collector._pause(this);

  @override
  Future<void> close() => _collector._close(this);
}

/// The maps open under one key and the walk they feed.
class _Session {
  _Session(this.key, this.uid, this.source);

  final String key;
  final String uid;
  final feeds = <_Feed>[];

  /// The most important map that joined, and the spot one of them is about.
  WalkSource source;
  _Target? target;

  /// The folder; null until the first point.
  String? id;
  WalkTrackFile? file;
  DateTime? startedAt;
  WalkPoint? last;
  int count = 0;

  /// Takes no more fixes.
  bool over = false;

  final writes = Queue<Future<void> Function()>();
  bool writing = false;

  /// The writes asked for so far, and what happens after the last one.
  Future<void> work = Future.value();
  Future<void> done = Future.value();

  /// The feed whose fixes count: the open one with the best source.
  _Feed? get active {
    _Feed? best;
    for (final f in feeds) {
      if (best == null || f.source.index < best.source.index) best = f;
    }
    return best;
  }

  _Meta get meta => _Meta(uid: uid, source: source, target: target);
}

/// What a walk needs to know of a spot.
class _Target {
  const _Target({
    required this.id,
    required this.name,
    required this.lat,
    required this.lng,
    required this.radiusM,
    required this.walkNeeded,
    required this.needsPhoto,
  });

  factory _Target.of(Spot spot) => _Target(
    id: spot.id,
    name: spot.name,
    lat: spot.lat,
    lng: spot.lng,
    radiusM: spot.radiusM.toDouble(),
    walkNeeded: spot.walkNeeded,
    needsPhoto: spot.cover == null,
  );

  factory _Target.fromJson(Map<String, Object?> j) => _Target(
    id: j['id']! as String,
    name: j['name']! as String,
    lat: (j['lat']! as num).toDouble(),
    lng: (j['lng']! as num).toDouble(),
    radiusM: (j['radiusM']! as num).toDouble(),
    walkNeeded: j['walkNeeded']! as bool,
    needsPhoto: j['needsPhoto']! as bool,
  );

  final String id;
  final String name;
  final double lat;
  final double lng;
  final double radiusM;
  final bool walkNeeded;
  final bool needsPhoto;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'lat': lat,
    'lng': lng,
    'radiusM': radiusM,
    'walkNeeded': walkNeeded,
    'needsPhoto': needsPhoto,
  };
}

/// `session.json`, next to the raw track: whose walk it is and what for, so a
/// later run can finish it.
class _Meta {
  const _Meta({required this.uid, required this.source, this.target});

  final String uid;
  final WalkSource source;
  final _Target? target;

  Map<String, Object?> toJson() => {
    'ownerUid': uid,
    'source': source.name,
    'target': target?.toJson(),
  };

  Future<void> write(Directory folder) async {
    final tmp = File('${folder.path}/$_metaFile.tmp');
    await tmp.writeAsString(jsonEncode(toJson()), flush: true);
    await tmp.rename('${folder.path}/$_metaFile');
  }

  static Future<_Meta?> read(Directory folder) async {
    try {
      final json = jsonDecode(
        await File('${folder.path}/$_metaFile').readAsString(),
      ) as Map<String, Object?>;
      final target = json['target'] as Map<String, Object?>?;
      return _Meta(
        uid: json['ownerUid']! as String,
        source: WalkSource.values.byName(json['source']! as String),
        target: target == null ? null : _Target.fromJson(target),
      );
    } on Object {
      return null;
    }
  }
}

/// The walk worth keeping and what it is for.
class _Found {
  const _Found.newSpot(this.track)
    : kind = SpotWalkKind.newSpot,
      state = WalkItemState.candidate,
      target = null;

  const _Found.unresolved(this.track)
    : kind = SpotWalkKind.newSpot,
      state = WalkItemState.unresolved,
      target = null;

  const _Found.fill(this.track, _Target this.target)
    : kind = SpotWalkKind.fillGap,
      state = WalkItemState.candidate;

  final WalkTrack track;
  final SpotWalkKind kind;
  final WalkItemState state;
  final _Target? target;
}
