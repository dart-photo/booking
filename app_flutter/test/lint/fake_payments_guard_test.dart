import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// be#25: release builds must not ship the fake-transfer UI. The dart-define is
// read in one file, the sheet is built in one file, and the button checks the
// compile-time constant before anything else.
void main() {
  final files = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();

  test("REAL_PAYMENTS is read only in payments_mode.dart", () {
    final offenders = [
      for (final f in files)
        if (f.path != 'lib/data/booking/payments_mode.dart' &&
            f.readAsStringSync().contains("'REAL_PAYMENTS'"))
          f.path,
    ];
    expect(offenders, isEmpty);
  });

  test('FakeTransferSheet is constructed only in fake_transfer_sheet.dart', () {
    final offenders = [
      for (final f in files)
        if (f.path != 'lib/features/payment/fake_transfer_sheet.dart' &&
            RegExp(r'FakeTransferSheet\(').hasMatch(f.readAsStringSync()))
          f.path,
    ];
    expect(offenders, isEmpty);
  });

  test('FakeTransferButton checks kFakePaymentsAllowed first', () {
    final src =
        File('lib/features/payment/fake_transfer_sheet.dart').readAsStringSync();
    final build =
        src.indexOf('Widget build(', src.indexOf('class FakeTransferButton'));
    final guard = src.indexOf('if (!kFakePaymentsAllowed', build);
    final sheet = src.indexOf('FakeTransferSheet(', build);
    expect(guard, greaterThan(build));
    expect(guard, lessThan(sheet));
  });

  test('payments_mode.dart derives the constant from kReleaseMode', () {
    final src = File('lib/data/booking/payments_mode.dart').readAsStringSync();
    expect(src, contains('const bool kFakePaymentsAllowed'));
    expect(src, contains('!kReleaseMode'));
  });
}
