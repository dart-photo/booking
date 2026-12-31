import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// be#16: the debug keystore is committed (public); release builds must never
// be signed with it, and must fail without the private upload key.
void main() {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the release build type does not use the debug signing config', () {
    final release = RegExp(r'release\s*\{[\s\S]*?\n\s{8}\}')
        .firstMatch(gradle.substring(gradle.indexOf('buildTypes')))!
        .group(0)!;
    expect(release, isNot(contains('getByName("debug")')));
  });

  test('a release build without the upload key fails', () {
    for (final name in [
      'STORE_FILE',
      'STORE_PASSWORD',
      'KEY_ALIAS',
      'KEY_PASSWORD',
    ]) {
      expect(gradle, contains('secret("DARTNOW_ANDROID_UPLOAD_$name")'));
    }
    expect(gradle, contains('GradleException'));
  });

  test('build settings come from DARTNOW_* variables, never from a file', () {
    expect(gradle, isNot(contains('key.properties')));
    expect(gradle, isNot(contains('.env"')));
    final names = RegExp(r'secret\("(\w+)"\)').allMatches(gradle);
    expect(names, isNotEmpty);
    for (final m in names) {
      expect(m.group(1), startsWith('DARTNOW_'));
    }
  });

  test('key.properties and keystores stay out of git', () {
    final ignore = File('android/.gitignore').readAsStringSync();
    expect(ignore, contains('key.properties'));
    expect(ignore, contains('**/*.jks'));
  });

  test('release build enables R8 minification and resource shrinking', () {
    final release = RegExp(r'release\s*\{[\s\S]*?\n\s{8}\}')
        .firstMatch(gradle.substring(gradle.indexOf('buildTypes')))!
        .group(0)!;
    expect(release, contains('isMinifyEnabled = true'));
    expect(release, contains('isShrinkResources = true'));
    expect(File('android/app/proguard-rules.pro').existsSync(), isTrue);
  });
}
