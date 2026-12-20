// test/battery/feed_data_battery_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the data layer opens no listener and runs no timer', () {
    for (final f in Directory(
      'lib/data/content',
    ).listSync().whereType<File>()) {
      final src = f.readAsStringSync();
      expect(src, isNot(contains('.snapshots(')), reason: f.path);
      expect(src, isNot(contains('Timer.periodic')), reason: f.path);
      expect(src, isNot(contains('StreamController')), reason: f.path);
    }
    final ports = File('lib/data/content/content_repositories.dart')
        .readAsStringSync();
    expect(ports, isNot(contains('Stream<')));
  });
}
