// test/data/content/photographer_summary_from_json_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/http_photographer_repository.dart';

void main() {
  test('photographerSummaryFromJson reads acceptanceRatePct', () {
    final p = photographerSummaryFromJson({
      'id': 'p1',
      'displayName': 'An',
      'responseMinutes': 12,
      'acceptanceRatePct': 87,
    })!;
    expect(p.responseMinutes, 12);
    expect(p.acceptanceRatePct, 87);
    final none = photographerSummaryFromJson({'id': 'p2', 'acceptanceRatePct': null})!;
    expect(none.acceptanceRatePct, isNull);
  });
}
