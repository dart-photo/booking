import 'dart:async';

import 'package:photobooking/data/location/fix_source.dart';
import 'package:photobooking/data/location/location_repository.dart';

/// A [FixSource] the test drives: every command is recorded in order.
class FakeFixSource implements FixSource {
  final _fixes = StreamController<LocationFix>.broadcast(sync: true);
  final _stops = StreamController<FixStop>.broadcast(sync: true);

  /// `start waitStill`, `setMode routeFar`, `stop`.
  final commands = <String>[];
  final prompts = <({String title, String body})>[];
  final notices = <FixNotice>[];
  int doneCalls = 0;

  void emit(LocationFix fix) => _fixes.add(fix);
  void endBy(FixStop stop) => _stops.add(stop);

  @override
  Stream<LocationFix> get fixes => _fixes.stream;

  @override
  Stream<FixStop> get stops => _stops.stream;

  @override
  Future<void> start(FixMode mode, FixNotice notice) async {
    commands.add('start ${mode.name}');
    notices.add(notice);
  }

  @override
  Future<void> setMode(FixMode mode, FixNotice notice) async {
    commands.add('setMode ${mode.name}');
    notices.add(notice);
  }

  @override
  Future<void> stop() async => commands.add('stop');

  @override
  Future<void> prompt({required String title, required String body}) async =>
      prompts.add((title: title, body: body));

  @override
  Future<void> done() async => doneCalls++;
}
