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
    expect(gradle, contains('ANDROID_UPLOAD_STORE_FILE'));
    expect(gradle, contains('key.properties'));
    expect(gradle, contains('GradleException'));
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
