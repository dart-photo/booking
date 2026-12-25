// lib/data/viewpoints/viewpoint_cache.dart
import 'dart:convert';
import 'dart:io';

import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';

/// The last public answer per spot, so the map opens without a network.
/// `<root>/viewpoints_cache/<spotId>.json`, written to a temp file and
/// renamed, so a crash never leaves a half file under the real name.
class ViewpointDiskCache {
  ViewpointDiskCache(Directory root)
    : _dir = Directory('${root.path}/viewpoints_cache');

  final Directory _dir;

  File _file(String spotId) =>
      File('${_dir.path}/${Uri.encodeComponent(spotId)}.json');

  /// Null when there is no copy or it cannot be read.
  Future<SpotViewpoints?> read(String spotId) async {
    try {
      final file = _file(spotId);
      if (!file.existsSync()) return null;
      final json = jsonDecode(await file.readAsString());
      if (json is! Map<String, dynamic>) return null;
      final at = DateTime.tryParse('${json['fetchedAt']}');
      if (at == null) return null;
      return spotViewpointsFromJson(json['data'], at).copyWith(fromDisk: true);
    } on Object {
      return null;
    }
  }

  /// Drops the copy of [spotId] (the spot is gone).
  Future<void> delete(String spotId) async {
    try {
      final file = _file(spotId);
      if (file.existsSync()) await file.delete();
    } on Object {
      return;
    }
  }

  /// [rawJson] is the body the server sent. Failures are swallowed: the cache
  /// is an optimisation.
  Future<void> write(
    String spotId,
    Object? rawJson, {
    DateTime? fetchedAt,
  }) async {
    try {
      await _dir.create(recursive: true);
      final file = _file(spotId);
      final tmp = File('${file.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'fetchedAt': (fetchedAt ?? DateTime.now()).toUtc().toIso8601String(),
          'data': rawJson,
        }),
        flush: true,
      );
      await tmp.rename(file.path);
    } on Object {
      return;
    }
  }
}
