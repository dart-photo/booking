import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the instant wire file and topics carry no Firebase import', () {
    for (final f in const [
      'lib/data/instant/instant_wire.dart',
      'lib/data/instant/instant_topics.dart',
      'lib/data/instant/http_instant_repository.dart',
    ]) {
      final text = File(f).readAsStringSync();
      expect(text.contains('cloud_firestore'), isFalse, reason: f);
      expect(text.contains('cloud_functions'), isFalse, reason: f);
    }
  });
}
