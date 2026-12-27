import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_json.dart';

void main() {
  final malformed = throwsA(
    isA<ApiException>().having((e) => e.code, 'code', ApiException.malformed),
  );

  test('reads the declared types and ignores the rest', () {
    final j = StaffJson({
      's': 'a',
      'n': null,
      'i': 2250000,
      'b': true,
      't': '2026-12-27T08:00:00.000Z',
      'o': {'s': 'b'},
      'l': [
        {'s': 'c'},
      ],
      'new': 1,
    });
    expect(j.str('s'), 'a');
    expect(j.optStr('n'), isNull);
    expect(j.optStr('absent'), isNull);
    expect(j.integer('i'), 2250000);
    expect(j.optInteger('n'), isNull);
    expect(j.boolean('b'), isTrue);
    expect(j.time('t'), DateTime.utc(2026, 12, 27, 8));
    expect(j.optTime('n'), isNull);
    expect(j.object('o').str('s'), 'b');
    expect(j.list('l', (e) => StaffJson(e).str('s')), ['c']);
  });

  test('refuses a missing or mistyped field', () {
    final j = StaffJson({
      's': 1,
      'money': 1.5,
      'local': '2026-12-27T08:00:00',
      'text': 'yesterdayZ',
      'n': null,
    });
    expect(() => StaffJson([]), malformed);
    expect(() => j.str('s'), malformed);
    expect(() => j.str('absent'), malformed);
    expect(() => j.optStr('s'), malformed);
    expect(() => j.integer('money'), malformed);
    expect(() => j.time('local'), malformed);
    expect(() => j.time('text'), malformed);
    expect(() => j.time('n'), malformed);
    expect(() => j.object('n'), malformed);
    expect(() => j.list('s', (e) => e), malformed);
  });
}
