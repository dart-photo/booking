// lib/data/viewpoints/queue/queue_store.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:photobooking/data/viewpoints/queue/queue_item.dart';

/// The offline capture queue on disk (D8): one folder per capture,
/// `<root>/viewpoint_queue/<clientId>/` with `item.json` and `p<n>.jpg`.
/// `item.json` is written to `item.json.tmp` and renamed, so a kill never
/// leaves a half file under the real name. Writes are serialized.
class ViewpointQueueStore {
  ViewpointQueueStore(Directory root)
    : _dir = Directory('${root.path}/viewpoint_queue');

  final Directory _dir;
  final _changes = StreamController<String>.broadcast();
  Future<void> _tail = Future.value();

  /// Whether a [watch] is still listening (tests assert none is leaked).
  @visibleForTesting
  bool get hasWatchers => _changes.hasListener;

  Directory _folder(String clientId) => Directory('${_dir.path}/$clientId');

  File photoFile(QueueItem item, QueuedPhoto p) =>
      File('${_folder(item.clientId).path}/${p.fileName}');

  /// Moves [photos] (aligned with `item.photos`) into the item folder, then
  /// writes `item.json` last: a folder without it is not an item.
  Future<void> enqueue(QueueItem item, List<File> photos) => _serial(() async {
    final folder = _folder(item.clientId);
    await folder.create(recursive: true);
    for (var i = 0; i < photos.length; i++) {
      final target = photoFile(item, item.photos[i]);
      final source = photos[i];
      if (source.absolute.path == target.absolute.path) continue;
      await source.copy(target.path);
      await source.delete();
    }
    await _write(item);
  });

  Future<void> put(QueueItem item) => _serial(() => _write(item));

  /// Rewrites an item that is still queued; false (and nothing written) when
  /// its `item.json` is gone, i.e. the collector deleted it meanwhile. Only
  /// [enqueue] creates a folder, so a late write of the sync engine can not
  /// bring a deleted capture back.
  Future<bool> update(QueueItem item) => _serial(() async {
    if (!File('${_folder(item.clientId).path}/item.json').existsSync()) {
      return false;
    }
    await _write(item);
    return true;
  });

  /// The item on disk now, null when it is gone or unreadable.
  Future<QueueItem?> read(String clientId) =>
      _serial(() => _read(_folder(clientId)));

  /// The items of [uid], oldest first; unreadable folders are skipped.
  Future<List<QueueItem>> list(String uid) async {
    if (!_dir.existsSync()) return const [];
    final items = <QueueItem>[];
    await for (final entry in _dir.list()) {
      if (entry is! Directory) continue;
      final item = await _read(entry);
      if (item != null && item.ownerUid == uid) items.add(item);
    }
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  Future<bool> hasItems(String uid) async => (await list(uid)).isNotEmpty;

  /// The items of [uid] now and after every change to one of them.
  Stream<List<QueueItem>> watch(String uid) {
    late StreamController<List<QueueItem>> out;
    StreamSubscription<String>? sub;
    var seq = 0;
    Future<void> emit() async {
      final mine = ++seq;
      final items = await list(uid);
      // A later change already read a newer list.
      if (mine == seq && !out.isClosed) out.add(items);
    }

    out = StreamController<List<QueueItem>>(
      onListen: () {
        sub = _changes.stream.where((u) => u == uid).listen((_) => emit());
        emit();
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }

  /// Deletes the folder with its photos.
  Future<void> remove(String clientId) => _serial(() async {
    final folder = _folder(clientId);
    final item = await _read(folder);
    if (folder.existsSync()) await folder.delete(recursive: true);
    if (item != null) _changes.add(item.ownerUid);
  });

  Future<void> _write(QueueItem item) async {
    final folder = _folder(item.clientId);
    await folder.create(recursive: true);
    final tmp = File('${folder.path}/item.json.tmp');
    await tmp.writeAsString(jsonEncode(item.toJson()), flush: true);
    await tmp.rename('${folder.path}/item.json');
    _changes.add(item.ownerUid);
  }

  Future<QueueItem?> _read(Directory folder) async {
    try {
      final file = File('${folder.path}/item.json');
      if (!file.existsSync()) return null;
      final json = jsonDecode(await file.readAsString());
      if (json is! Map<String, Object?>) return null;
      return QueueItem.fromJson(json);
    } on Object {
      return null;
    }
  }

  Future<T> _serial<T>(Future<T> Function() body) {
    final run = _tail.then((_) => body());
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }
}
