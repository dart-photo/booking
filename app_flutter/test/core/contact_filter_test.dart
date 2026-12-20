import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';

/// Runs every row of test/fixtures/contact_filter_cases.json, a copy of
/// packages/domain/test/fixtures/contact_filter_cases.json in booking-be
/// (be#84): the client and the server filter must agree on every one. Copy the
/// file again when the backend changes it (see test/data/contracts/README.md).
/// Row shape: `{text, lines?, expect, note}`; rows with `lines` also run
/// through [findContactLeakInLines].
ContactLeak? _leak(String? name) =>
    name == null ? null : ContactLeak.values.firstWhere((l) => l.name == name);

void main() {
  final rows = (jsonDecode(
    File('test/fixtures/contact_filter_cases.json').readAsStringSync(),
  ) as List).cast<Map<String, dynamic>>();

  test('the table is not empty', () => expect(rows.length, greaterThan(20)));

  group('findContactLeak matches the server table', () {
    for (final row in rows) {
      final text = row['text'] as String;
      final want = _leak(row['expect'] as String?);
      test('"$text" -> ${row['expect']} (${row['note']})', () {
        expect(findContactLeak(text), want);
      });
      final lines = row['lines'] as List?;
      if (lines != null) {
        test('lines ${lines.join(' | ')} -> ${row['expect']}', () {
          expect(findContactLeakInLines(lines.cast<String>()), want);
        });
      }
    }
  });

  test('words the server allows pass', () {
    expect(findContactLeak('Chỉnh ảnh chuẩn đăng Facebook'), isNull);
    expect(findContactLeak('Gửi ảnh qua WhatsApp hoặc Telegram'), isNull);
    expect(findContactLeak('Phối đồ kiểu Zalora'), isNull);
    expect(findContactLeak('Gói @ studio'), isNull);
  });
}
