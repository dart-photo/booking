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
///
/// The H3 groups below port booking-be
/// packages/domain/test/contact_filter_bypass.test.ts: the bypasses found in
/// the security audit and the legitimate texts that must keep passing.
ContactLeak? _leak(String? name) =>
    name == null ? null : ContactLeak.values.firstWhere((l) => l.name == name);

void _expectAll(List<(String, ContactLeak?)> cases) {
  for (final (text, kind) in cases) {
    test('${jsonEncode(text)} -> ${kind?.name}', () {
      expect(findContactLeak(text), kind);
    });
  }
}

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
    expect(findContactLeak('Phối đồ kiểu Zalora'), isNull);
    expect(findContactLeak('Gói @ studio'), isNull);
  });

  test('H3: naming WhatsApp or Telegram is refused, as on the server', () {
    expect(
      findContactLeak('Gửi ảnh qua WhatsApp hoặc Telegram'),
      ContactLeak.social,
    );
  });

  group('normaliseForContactCheck (H3)', () {
    for (final (input, want) in <(String, String)>[
      ('０９１２ ①②③ ⁴⁵ ＠', '0912 123 45 @'),
      (
        '09\u{200B}12\u{200C}34\u{200D}56\u{2060}\u{AD}78\u{FEFF}',
        '0912345678',
      ),
      ('0\u{FE0F}\u{20E3}9\u{FE0F}\u{20E3}', '09'),
      ('٠٩١٢', '0912'),
      ('۰۹۱۲', '0912'),
      ('०९१२', '0912'),
      ('๐๙๑๒', '0912'),
      ('𝟎𝟗𝟏𝟐', '0912'),
      ('Không chín Đặt lịch kỷ yếu', 'Không chín Đặt lịch kỷ yếu'),
    ]) {
      test('${jsonEncode(input)} -> ${jsonEncode(want)}', () {
        expect(normaliseForContactCheck(input), want);
      });
    }
    test('composes decomposed Vietnamese like NFKC (diacritics kept)', () {
      expect(
        normaliseForContactCheck('Kho\u{302}ng chi\u{301}n'),
        'Không chín',
      );
      expect(normaliseForContactCheck('e\u{323}\u{302}'), 'ệ');
    });
    test('folds mathematical, circled and squared letters (NFKC)', () {
      expect(normaliseForContactCheck('𝐳𝐚𝐥𝐨 Ⓩⓐⓛⓞ 🄰'), 'zalo Zalo A');
    });
  });

  group('phone bypasses (H3)', () {
    _expectAll([
      ('０９１２３４５６７８', ContactLeak.phone),
      ('gọi ０９１２ ３４５ ６７８', ContactLeak.phone),
      ('09\u{200B}12\u{200B}345\u{200B}678', ContactLeak.phone),
      (
        '0\u{2063}9\u{2063}1\u{2063}2\u{2063}3\u{2063}4\u{2063}5\u{2063}6\u{2063}7\u{2063}8',
        ContactLeak.phone,
      ),
      (
        '0\u{FE0F}\u{20E3}9\u{FE0F}\u{20E3}1\u{FE0F}\u{20E3}2\u{FE0F}\u{20E3}3\u{FE0F}\u{20E3}4\u{FE0F}\u{20E3}5\u{FE0F}\u{20E3}6\u{FE0F}\u{20E3}7\u{FE0F}\u{20E3}8\u{FE0F}\u{20E3}',
        ContactLeak.phone,
      ),
      ('٠٩١٢٣٤٥٦٧٨', ContactLeak.phone),
      ('๐๙๑๒๓๔๕๖๗๘', ContactLeak.phone),
      ('①②③④⑤⑥⑦⑧⑨', ContactLeak.phone),
      ('0912.345.678đ', ContactLeak.phone),
      ('0912.345.678 đ', ContactLeak.phone),
      ('0912,345,678₫', ContactLeak.phone),
      ('912.345.678đ', ContactLeak.phone),
      ('84.912.345.678 vnđ', ContactLeak.phone),
      ('09/12/3456/78', ContactLeak.phone),
      ('09/12/34 56 78', ContactLeak.phone),
      ('0912/345/678', ContactLeak.phone),
      ('0912,345,678', ContactLeak.phone),
      ('0912_345_678', ContactLeak.phone),
      ('0912|345|678', ContactLeak.phone),
      ('0912 * 345 * 678', ContactLeak.phone),
      ('0912 ~ 345 ~ 678', ContactLeak.phone),
      ('+84|912|345|678', ContactLeak.phone),
      ('sđt: 0912+345+678', ContactLeak.phone),
      ('không chín một hai | ba bốn năm | sáu bảy tám', ContactLeak.phone),
    ]);
    test('the circled-zero case is caught', () {
      expect(findContactLeak('⓪⑨①②③④⑤⑥⑦⑧'), ContactLeak.phone);
    });
    test('the digit-only fallback catches any separator', () {
      expect(findContactLeak('gọi 0912|345|678 nhé'), ContactLeak.phone);
      expect(
        findContactLeakInLines(['gọi 0912|345', '678 nhé']),
        ContactLeak.phone,
      );
    });
  });

  group('e-mail and link bypasses (H3)', () {
    _expectAll([
      ('minhtri＠gmail.com', ContactLeak.email),
      ('minhtri @ gmail . com', ContactLeak.email),
      ('minhtri at gmail dot com', ContactLeak.email),
      ('minhtri (at) gmail (dot) com', ContactLeak.email),
      ('minhtri[at]gmail[dot]com', ContactLeak.email),
      ('minhtri a còng gmail chấm com', ContactLeak.email),
      ('minhtri(at)gmail(.)com', ContactLeak.email),
      ('gmail: minhtri @ gmail.com', ContactLeak.email),
      ('xem minhtri dot vn', ContactLeak.link),
      ('zalo(.)me/minhtri', ContactLeak.link),
      ('minhtri.co', ContactLeak.link),
      ('minhtri.app', ContactLeak.link),
      ('minhtri.xyz', ContactLeak.link),
      ('minhtri.info', ContactLeak.link),
      ('minhtri.site', ContactLeak.link),
      ('minhtri.online', ContactLeak.link),
      ('minhtri.store', ContactLeak.link),
      ('wa.me/84912345678', ContactLeak.link),
      ('bit.ly/abc', ContactLeak.link),
    ]);
  });

  group('messaging app bypasses (H3)', () {
    _expectAll([
      ('nhắn za1o nhé', ContactLeak.zalo),
      ('zal0 mình nhé', ContactLeak.zalo),
      ('z@lo', ContactLeak.zalo),
      ('z a l o', ContactLeak.zalo),
      ('Z.A.L.O', ContactLeak.zalo),
      ('z-a-l-o', ContactLeak.zalo),
      ('z\u{200B}a\u{200B}l\u{200B}o', ContactLeak.zalo),
      ('ｚａｌｏ', ContactLeak.zalo),
      ('zálô', ContactLeak.zalo),
      ('nhắn viber nhé', ContactLeak.social),
      ('v i b e r', ContactLeak.social),
      ('liên hệ Telegram', ContactLeak.social),
      ('t.e.l.e.g.r.a.m', ContactLeak.social),
      ('qua WhatsApp', ContactLeak.social),
      ('whats app', ContactLeak.social),
      ('w h a t s a p p', ContactLeak.social),
      ('wechat', ContactLeak.social),
      ('skype', ContactLeak.social),
      ('kakaotalk', ContactLeak.social),
      ('viber: minhtri', ContactLeak.social),
      ('𝐳𝐚𝐥𝐨', ContactLeak.zalo),
    ]);
  });

  group('legitimate texts stay clean (H3)', () {
    _expectAll([
      ('giá 3.000.000đ', null),
      ('ngân sách 1.000.000.000₫', null),
      ('tổng 1.000.000.000đ', null),
      ('gói cưới 120.000.000đ', null),
      ('chỉ 84.000đ một tấm', null),
      ('giá 840.000 VNĐ', null),
      ('Giá 1.500.000₫ ngày 2/9', null),
      ('2/9/2026', null),
      ('02/09/2026 - 05/09/2026', null),
      ('Lịch trống 01/10, 02/10, 03/10, 04/10', null),
      ('Đặt lịch chụp kỷ yếu 15/10, giá 2.500.000₫', null),
      ('70-200mm f2.8', null),
      ('Sony A7 IV, 24-70mm f/2.8, 85mm f/1.4', null),
      ('Gói 3 giờ 40 ảnh', null),
      ('Kinh nghiệm 10 năm, 500 khách, 35mm, 85mm', null),
      ('Giải thưởng 2019, 2021, 2023', null),
      ('Kỷ yếu lớp 12A1, 42 bạn', null),
      ('từ 7:00 đến 11:00', null),
      ('Studio Mây', null),
      ('Chụp ảnh at Hồ Gươm, chấm điểm 10/10', null),
      ('Không ngại đi xa, chụp sau 5 giờ chiều', null),
      ('Áo dài, váy cưới, vest', null),
      ('phong cách Hàn Quốc, chụp ngoại cảnh', null),
    ]);
  });
}
