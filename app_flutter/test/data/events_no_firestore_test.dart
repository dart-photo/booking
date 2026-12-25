// be#56 Task 16: the event and pass models, ports and fakes carry no Firebase
// type; only the Firestore adapters (`firestore_*`, `firebase_*` files) may
// import cloud_firestore, cloud_functions or firebase_*.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('only firestore_* and firebase_* files of events and passes import Firebase', () {
    final offenders = <String>[];
    final firebase = RegExp(r'cloud_firestore|cloud_functions|package:firebase_');
    for (final dir in ['events', 'passes']) {
      for (final f in Directory('lib/data/$dir').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final name = f.path.split('/').last;
        if (name.startsWith('firestore_') || name.startsWith('firebase_')) continue;
        if (firebase.hasMatch(f.readAsStringSync())) offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
