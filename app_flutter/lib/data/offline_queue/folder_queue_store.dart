// lib/data/offline_queue/folder_queue_store.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:photobooking/data/offline_queue/queue_entry.dart';

/// An offline queue on disk: one folder per item,
/// `<root>/<folder>/<clientId>/`, with `item.json` and the item's own files.
/// `item.json` is written to `item.json.tmp` and renamed, so a kill never
/// leaves a half file under the real name; a folder without it is not an
/// item. Writes are serialized.
class FolderQueueStore<T extends QueueEntry> {
  FolderQueueStore(
    Directory root, {
    required String folder,
    required this._fromJson,
  }) : _dir = Directory('${root.path}/$folder');

  final Directory _dir;
  final T Function(Map<String, Object?> json) _fromJson;
  final _changes = StreamController<String>.broadcast();
  Future<void> _tail = Future.value();

  /// Whether a [watch] is still listening (tests assert none is leaked).
  @visibleForTesting
  bool get hasWatchers => _changes.hasListener;

  Directory folderOf(String clientId) => Directory('${_dir.path}/$clientId');

  Future<void> put(T item) => serial(() => write(item));

  /// Rewrites an item that is still queued; false (and nothing written) when
  /// its `item.json` is gone, i.e. the user deleted it meanwhile. A late
  /// write of the runner can not bring a deleted item back.
  Future<bool> update(T item) => serial(() async {
    if (!File('${folderOf(item.clientId).path}/item.json').existsSync()) {
      return false;
    }
    await write(item);
    return true;
  });

  /// The item on disk now, null when it is gone or unreadable.
  Future<T?> read(String clientId) => serial(() => _read(folderOf(clientId)));

  /// [read] for a step that already runs inside [serial].
  @protected
  Future<T?> readInStep(String clientId) => _read(folderOf(clientId));

  /// The items of [uid], oldest first; unreadable folders are skipped.
  Future<List<T>> list(String uid) => _list((i) => i.ownerUid == uid);

  /// The items of every owner, oldest first.
  Future<List<T>> listAll() => _list((_) => true);

  Future<List<T>> _list(bool Function(T item) test) async {
    if (!_dir.existsSync()) return const [];
    final items = <T>[];
    await for (final entry in _dir.list()) {
      if (entry is! Directory) continue;
      final item = await _read(entry);
      if (item != null && test(item)) items.add(item);
    }
    items.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return items;
  }

  Future<bool> hasItems(String uid) async => (await list(uid)).isNotEmpty;

  /// The items of [uid] now and after every change to one of them.
  Stream<List<T>> watch(String uid) {
    late StreamController<List<T>> out;
    StreamSubscription<String>? sub;
    var seq = 0;
    Future<void> emit() async {
      final mine = ++seq;
      final items = await list(uid);
      // A later change already read a newer list.
      if (mine == seq && !out.isClosed) out.add(items);
    }

    out = StreamController<List<T>>(
      onListen: () {
        sub = _changes.stream.where((u) => u == uid).listen((_) => emit());
        emit();
      },
      onCancel: () => sub?.cancel(),
    );
    return out.stream;
  }

  /// Deletes the folder with its files.
  Future<void> remove(String clientId) => serial(() async {
    final folder = folderOf(clientId);
    final item = await _read(folder);
    if (folder.existsSync()) await folder.delete(recursive: true);
    if (item != null) _changes.add(item.ownerUid);
  });

  /// Writes `item.json`, creating the folder; call it inside [serial].
  @protected
  Future<void> write(T item) async {
    final folder = folderOf(item.clientId);
    await folder.create(recursive: true);
    final tmp = File('${folder.path}/item.json.tmp');
    await tmp.writeAsString(jsonEncode(item.toJson()), flush: true);
    await tmp.rename('${folder.path}/item.json');
    _changes.add(item.ownerUid);
  }

  Future<T?> _read(Directory folder) async {
    try {
      final file = File('${folder.path}/item.json');
      if (!file.existsSync()) return null;
      final json = jsonDecode(await file.readAsString());
      if (json is! Map<String, Object?>) return null;
      return _fromJson(json);
    } on Object {
      return null;
    }
  }

  /// Runs [body] after every write asked for before it.
  @protected
  Future<R> serial<R>(Future<R> Function() body) {
    final run = _tail.then((_) => body());
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }
}
