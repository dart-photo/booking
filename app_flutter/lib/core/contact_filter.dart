/// What [findContactLeak] found.
enum ContactLeak { phone, email, link, zalo, social }

// Port of booking-be packages/domain/src/contact_filter.ts (job posts plan
// Decision 15, be#84), kept identical so the client blocks exactly what the server refuses: money
// like "1.000.000.000₫" and dates like "2/9/2026" are removed first so prices never read as phone
// numbers; digits may be split by spaces, dots, dashes or brackets; spoken digits ("không chín
// không ba…") count as digits. test/fixtures/contact_filter_cases.json is shared with the server.
final _money = RegExp(
  r'\d{1,3}(?:[.,]\d{3})+\s*(?:₫|đ|vnđ|vnd)',
  caseSensitive: false,
);
final _dateDmy = RegExp(r'\b\d{1,2}/\d{1,2}(?:/\d{2,4})?\b');
final _phone = RegExp(r'(?:\+?84|0)(?:[\s.\-()]*\d){8,10}(?!\d)');
final _longDigits = RegExp(r'(?:\d[\s.\-()]*){9,}');
final _email = RegExp(r'[^\s@]+@[^\s@]+\.[a-z]{2,}', caseSensitive: false);
final _link = RegExp(
  r'(https?:\/\/|www\.|\b(?:zalo\.me|fb\.com|facebook\.com|m\.me|t\.me)\b|\b[a-z0-9-]+\.(?:vn|com|me|net|org|io|link|ly)\b)',
  caseSensitive: false,
);
final _zalo = RegExp(r'\bzalo\b', caseSensitive: false);
final _social = RegExp(
  r'(?:\b(?:facebook|fb|messenger|insta|instagram|ig|tiktok|tele|telegram|whatsapp|wa)\b[\s:./-]{0,3}[a-z0-9._]{3,}|@[a-z0-9._]{3,30})',
  caseSensitive: false,
);

/// Whole word that also works for words ending in a non-ASCII letter (`\b`
/// never matches after `ư`).
RegExp _word(String alternatives) => RegExp(
  '(?<![\\p{L}\\d])$alternatives(?![\\p{L}\\d])',
  caseSensitive: false,
  unicode: true,
);

final _spoken = <(RegExp, String)>[
  (_word('(?:không|khong)'), '0'),
  (_word('(?:một|mot)'), '1'),
  (_word('hai'), '2'),
  (_word('ba'), '3'),
  (_word('(?:bốn|bon|tư|tu)'), '4'),
  (_word('(?:năm|nam|lăm|lam)'), '5'),
  (_word('(?:sáu|sau)'), '6'),
  (_word('(?:bảy|bay)'), '7'),
  (_word('(?:tám|tam)'), '8'),
  (_word('(?:chín|chin)'), '9'),
  (_word('linh'), '0'),
];

String _normaliseSpoken(String text) {
  var out = text;
  for (final (re, digit) in _spoken) {
    out = out.replaceAll(re, digit);
  }
  return out;
}

ContactLeak? _detect(String text) {
  final t = text.replaceAll(_money, ' ').replaceAll(_dateDmy, ' ');
  if (_email.hasMatch(t)) return ContactLeak.email;
  if (_link.hasMatch(t)) return ContactLeak.link;
  if (_social.hasMatch(t)) return ContactLeak.social;
  final spoken = _normaliseSpoken(t);
  if (_phone.hasMatch(spoken) || _longDigits.hasMatch(spoken)) {
    return ContactLeak.phone;
  }
  if (_zalo.hasMatch(t)) return ContactLeak.zalo;
  return null;
}

/// The first contact detail in [text] (phone, e-mail, link, Zalo or social
/// handle), or null. The server's `findContactLeak` stays the authority; the
/// shared table test/fixtures/contact_filter_cases.json keeps the two in step.
ContactLeak? findContactLeak(String text) => _detect(text);

/// The same check over OCR lines: they are joined with a space first, so a
/// number split across two lines still reads as one.
ContactLeak? findContactLeakInLines(List<String> lines) =>
    lines.isEmpty ? null : _detect(lines.join(' '));
