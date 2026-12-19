import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// be#30: raw exceptions can carry internal codes, paths or server detail.
// UI code shows errorMessage(...) / a feature mapper / UserFacingError.
final _patterns = <RegExp>[
  RegExp(r"'Lỗi: \$"), // 'Lỗi: $err', 'Lỗi: ${err.code}'
  RegExp(r'\b(e|err|error)\.toString\(\)'),
  RegExp(r"Text\(\s*'\$\{?(e|err|error)\b"),
];

void main() {
  test('no UI code shows a raw error', () {
    final offenders = <String>[];
    for (final dir in [Directory('lib/features'), Directory('lib/core')]) {
      for (final f in dir.listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        // The mapper itself inspects the text to classify network errors.
        if (f.path.endsWith('core/widgets/error_state.dart')) continue;
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i];
          if (line.trimLeft().startsWith('//')) continue;
          if (line.contains('debugPrint(') || line.contains('log(')) continue;
          if (_patterns.any((p) => p.hasMatch(line))) {
            offenders.add('${f.path}:${i + 1}: ${line.trim()}');
          }
        }
      }
    }
    expect(
      offenders,
      isEmpty,
      reason: 'Show errorMessage(e, l10n) or a feature mapper instead.',
    );
  });
}
