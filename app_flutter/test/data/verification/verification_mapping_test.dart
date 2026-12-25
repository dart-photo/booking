import 'package:flutter_test/flutter_test.dart';

import 'package:photobooking/data/verification/verification.dart';

void main() {

  test('the rules version is the provider rules date', () {
    expect(providerRulesVersion, '2026-10-06');
  });
}
