// lib/data/spot_walks/track/walk_track_file.dart
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:photobooking/data/spot_walks/track/walk_track.dart';

/// A walk on disk, one JSON object per line: `{"v":1,"startedAt":…}`, then a
/// point per line, and `{"break":true}` where the recording was interrupted.
///
/// A line goes to the operating system at once, so killing the app loses at
/// most the line being written; the disk is forced every [walkFlushEvery].
/// Calls may overlap: they run in the order they were made.
class WalkTrackFile {
  WalkTrackFile(this._file, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final File _file;
  final DateTime Function() _now;
  RandomAccessFile? _out;
  Future<void> _tail = Future.value();
  late DateTime _flushedAt;
  int _lastT = 0;

  /// A point was written since the start or the last break.
  bool _hasPoints = false;

  /// Starts an empty walk, replacing what the file held.
  Future<void> begin(DateTime startedAt) => _serial(() async {
    await _close();
    await _file.parent.create(recursive: true);
    final out = _out = await _file.open(mode: FileMode.writeOnly);
    _lastT = 0;
    _hasPoints = false;
    _flushedAt = _now();
    await out.writeString('${_header(startedAt)}\n');
  });

  /// Adds [p]; a clock that went back counts as standing still.
  Future<void> append(WalkPoint p) => _serial(() async {
    final out = _open;
    _lastT = math.max(_lastT, p.t);
    _hasPoints = true;
    await out.writeString('${jsonEncode(p.withT(_lastT).toJson())}\n');
    final now = _now();
    if (now.difference(_flushedAt) >= walkFlushEvery) {
      await out.flush();
      _flushedAt = now;
    }
  });

  /// The next point starts a new part.
  Future<void> markBreak() => _serial(() async {
    if (!_hasPoints) return;
    _hasPoints = false;
    await _open.writeString('$_break\n');
  });

  Future<void> flush() => _serial(() async {
    await _out?.flush();
    _flushedAt = _now();
  });

  Future<void> close() => _serial(_close);

  /// Writes [t] in place of the file, through a temporary file. Ends the
  /// recording.
  Future<void> replace(WalkTrack t) => _serial(() async {
    await _close();
    final lines = StringBuffer()..writeln(_header(t.startedAt));
    for (var i = 0; i < t.points.length; i++) {
      if (t.breaks.contains(i)) lines.writeln(_break);
      lines.writeln(jsonEncode(t.points[i].toJson()));
    }
    final tmp = File('${_file.path}.tmp');
    await tmp.writeAsString('$lines', flush: true);
    await tmp.rename(_file.path);
  });

  /// The walk in [file]; null when there is none or its first line is not
  /// ours. A line that cannot be read (the app was killed while writing it)
  /// is left out.
  static Future<WalkTrack?> read(File file) async {
    final List<String> lines;
    try {
      lines = const LineSplitter().convert(
        utf8.decode(await file.readAsBytes(), allowMalformed: true),
      );
    } on FileSystemException {
      return null;
    }
    final head = lines.isEmpty ? null : _decode(lines.first);
    final startedAt = DateTime.tryParse('${head?['startedAt']}');
    if (head?['v'] != 1 || startedAt == null) return null;
    final points = <WalkPoint>[];
    final breaks = <int>{};
    for (final line in lines.skip(1)) {
      final json = _decode(line);
      if (json == null) continue;
      if (json['break'] == true) {
        if (points.isNotEmpty) breaks.add(points.length);
        continue;
      }
      try {
        points.add(WalkPoint.fromJson(json));
      } on Object {
        continue;
      }
    }
    // A break nothing followed.
    breaks.remove(points.length);
    return WalkTrack(startedAt: startedAt, points: points, breaks: breaks);
  }

  static const _break = '{"break":true}';

  static String _header(DateTime startedAt) =>
      jsonEncode({'v': 1, 'startedAt': startedAt.toUtc().toIso8601String()});

  static Map<String, Object?>? _decode(String line) {
    try {
      final json = jsonDecode(line);
      return json is Map<String, Object?> ? json : null;
    } on FormatException {
      return null;
    }
  }

  RandomAccessFile get _open =>
      _out ?? (throw StateError('the walk file is not open'));

  Future<void> _close() async {
    final out = _out;
    _out = null;
    if (out == null) return;
    try {
      await out.flush();
    } finally {
      await out.close();
    }
  }

  Future<void> _serial(Future<void> Function() body) {
    final run = _tail.then((_) => body());
    _tail = run.then<void>((_) {}, onError: (Object _) {});
    return run;
  }
}
