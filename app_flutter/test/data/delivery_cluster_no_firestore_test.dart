// be#55 Task 15: the delivery cluster's models, ports and fakes carry no
// Firestore type; only the Firestore adapters may import cloud_firestore.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only firestore_*_repository.dart files of the cluster import cloud_firestore', () {
    final offenders = <String>[];
    for (final dir in ['delivery', 'review', 'disputes', 'support']) {
      for (final f in Directory('lib/data/$dir').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final name = f.path.split('/').last;
        if (RegExp(r'^firestore_.*_repository\.dart$').hasMatch(name)) continue;
        if (f.readAsStringSync().contains('cloud_firestore')) {
          offenders.add(f.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
