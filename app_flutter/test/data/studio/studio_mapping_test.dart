import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/studio/studio_relation.dart';

void main() {
  group('studioRelationFrom', () {

    test('closed statuses are not open', () {
      for (final s in [
        RelationStatus.declined,
        RelationStatus.cancelled,
        RelationStatus.expired,
        RelationStatus.left,
        RelationStatus.removed,
      ]) {
        expect(s.isOpen, isFalse, reason: s.name);
      }
    });
  });
}
