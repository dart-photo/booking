// The Flutter workflow runs on every PR and push, so it must stay a test
// workflow, and its shards must keep splitting files with the history the
// affected-test detector needs.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final flutter = File('../.github/workflows/flutter.yml').readAsStringSync();
  final release = File('../.github/workflows/release.yml').readAsStringSync();

  test('PRs and pushes build no app; the release workflow does', () {
    expect(flutter, isNot(contains('flutter build')));
    expect(flutter, isNot(contains('macos-')));
    expect(release, contains('flutter build apk --release'));
    expect(release, contains('check-release-no-fake-payments.sh'));
    expect(release, contains('flutter build ios'));
    expect(release, isNot(contains('pull_request')));
    expect(release, isNot(contains('push:')));
  });

  test('the shards fetch the whole history', () {
    // Not an expression: `cond && 0 || 1` is always 1, and with one commit
    // the detector fails and every PR runs all tests.
    final depths = RegExp(
      r'^\s*fetch-depth: *(.*)$',
      multiLine: true,
    ).allMatches(flutter).map((m) => m.group(1)!.trim());
    expect(depths, ['0']);
  });

  test('the shards split files, not tests', () {
    expect(flutter, isNot(contains('--total-shards="')));
  });
}
