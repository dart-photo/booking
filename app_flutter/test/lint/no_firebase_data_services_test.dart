import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// booking-be#60: Firebase is Auth, FCM and (be#27) App Check only. Firestore,
// Cloud Functions and Firebase Storage are gone; the self-hosted API is the
// only backend. The
// package names are assembled from parts so this file does not match itself.
const _removed = [
  ['cloud', '_firestore'],
  ['cloud', '_functions'],
  ['firebase', '_storage'],
  ['fake_cloud', '_firestore'],
];

/// Where the kept Firebase plugins (core, auth, messaging, app check) may be
/// imported.
const _firebaseAllowed = [
  'lib/data/app_check/',
  'lib/data/auth/',
  'lib/data/push/',
  // Phone sign-in check of S21 (Firebase Auth phone verification).
  'lib/data/verification/firebase_phone_verifier.dart',
  'lib/firebase_options.dart',
  'lib/main.dart',
];

const _firebaseKept = [
  'firebase_core',
  'firebase_auth',
  'firebase_messaging',
  'firebase_app_check',
];

/// be#27: the App Check SDK is reached only through `lib/data/app_check/`
/// (token source, activation) and `lib/main.dart` (start-up).
const _appCheckAllowed = ['lib/data/app_check/', 'lib/main.dart'];

Iterable<File> _dartFiles(List<String> roots) sync* {
  for (final root in roots) {
    final dir = Directory(root);
    if (!dir.existsSync()) continue;
    for (final f in dir.listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart')) yield f;
    }
  }
}

final _firebaseImport = RegExp(
  r'''^\s*(?:import|export)\s+['"]package:(firebase_[a-z_]+)/''',
  multiLine: true,
);

void main() {
  test('no data-service imports in the app', () {
    final needles = [for (final p in _removed) 'package:${p.join()}/'];
    final offenders = <String>[];
    for (final f in _dartFiles(['lib', 'test', 'integration_test'])) {
      final text = f.readAsStringSync();
      for (final n in needles) {
        if (text.contains(n)) offenders.add('${f.path}: $n');
      }
    }
    expect(offenders, isEmpty);
  });

  test('firebase plugins are Auth and FCM only, in the allowed folders', () {
    final offenders = <String>[];
    for (final f in _dartFiles(['lib'])) {
      final path = f.path.replaceAll(r'\', '/');
      for (final m in _firebaseImport.allMatches(f.readAsStringSync())) {
        final pkg = m.group(1)!;
        if (!_firebaseKept.contains(pkg)) {
          offenders.add('$path: $pkg is not one of $_firebaseKept');
        } else if (!_firebaseAllowed.any(path.startsWith)) {
          offenders.add('$path: $pkg outside $_firebaseAllowed');
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('firebase_app_check only in lib/data/app_check/ and lib/main.dart', () {
    final offenders = <String>[];
    for (final f in _dartFiles(['lib'])) {
      final path = f.path.replaceAll(r'\', '/');
      for (final m in _firebaseImport.allMatches(f.readAsStringSync())) {
        if (m.group(1) == 'firebase_app_check' &&
            !_appCheckAllowed.any(path.startsWith)) {
          offenders.add('$path: firebase_app_check outside $_appCheckAllowed');
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('pubspec.yaml does not depend on the removed packages', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final deps = RegExp(
      r'^\s{2}([a-z0-9_]+):',
      multiLine: true,
    ).allMatches(pubspec).map((m) => m.group(1)!).toSet();
    final removed = [for (final p in _removed) p.join()];
    expect(deps.intersection(removed.toSet()), isEmpty);
  });
}
