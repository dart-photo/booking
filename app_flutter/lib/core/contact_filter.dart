/// What [findContactLeak] found.
enum ContactLeak { phone, email, link, zalo, social }

// Port of booking-be packages/domain/src/contact_filter.ts (job posts plan
// Decision 15, be#84; bypass hardening H3), kept identical so the client blocks
// exactly what the server refuses. test/fixtures/contact_filter_cases.json is
// shared with the server.
//
// Money like "1.000.000.000₫" and dates like "2/9/2026" are removed first so
// prices/dates never read as phone numbers; digits may be split by spaces,
// dots, dashes, brackets, slashes, commas or underscores (H3), and a last
// digit-only pass catches any other separator. The unit must end the word
// ("0987.654.321 để" is a phone, not a price; be#153) and the amount must not
// start inside a longer run of digits.
//
// Before matching, the text is normalised (H3, [normaliseForContactCheck]):
// NFKC (full-width ＠ and ０-９, circled and superscript digits), invisible
// format characters (\p{Cf}) and leftover combining marks (\p{M}) are removed,
// and every Unicode decimal digit (\p{Nd}) becomes its ASCII digit. Dart has no
// Unicode normalisation in its SDK, so NFKC is done with the tables at the end
// of this file (generated from Python's unicodedata): the compatibility
// mappings whose result is ASCII, and the canonical compositions of Latin
// letters, so decomposed Vietnamese keeps its diacritics as the server's NFKC
// does.
final _money = RegExp(
  r'(?<![\d.,])\d{1,3}(?:[.,]\d{3})+\s*(?:₫|vnđ|vnd|đồng|đ)(?![\p{L}\d])',
  caseSensitive: false,
  unicode: true,
);
// A day/month(/year) that is not part of a longer run of digits
// ("09/12/3456/78" is not a date).
final _dateDmy = RegExp(
  r'(?<![\d/.-])(?:0?[1-9]|[12]\d|3[01])\/(?:0?[1-9]|1[0-2])(?:\/(?:\d{4}|\d{2}))?(?!\d|[/.-]\d)',
);
const _sep = r'[\s.\-()/,_]';
final _phone = RegExp('(?<!\\d)(?:\\+?84|0)(?:$_sep*\\d){8,10}(?!\\d)');
final _longDigits = RegExp(r'(?:\d[\s.\-()/_]*){9,}');
// The digit-only fallback: a number token starting with 0 or 84 followed by 8
// to 10 more digits.
final _digitsOnlyPhone = RegExp(r'^(?:0|84)\d{8,10}');
final _email = RegExp(r'[^\s@]+@[^\s@]+\.[a-z]{2,}', caseSensitive: false);
const _tlds =
    'vn|com|me|net|org|io|link|ly|co|app|xyz|info|biz|site|online|store|shop|'
    'top|pro|page|dev|asia|cc|tv|club|art|website|space|tech|edu|gov|us|uk';
final _link = RegExp(
  '(https?:\\/\\/|www\\.|\\b(?:zalo\\.me|fb\\.com|facebook\\.com|m\\.me|t\\.me|wa\\.me|bit\\.ly)\\b|\\b[a-z0-9-]+\\.(?:$_tlds)\\b)',
  caseSensitive: false,
);
final _zalo = RegExp(r'\bzalo\b', caseSensitive: false);
final _social = RegExp(
  r'(?:\b(?:facebook|fb|messenger|insta|instagram|ig|tiktok|tele|telegram|whatsapp|wa|viber)\b[\s:./-]{0,3}[a-z0-9._]{3,}|@[a-z0-9._]{3,30})',
  caseSensitive: false,
);

/// Letters of a name with any run of separators between them, as a whole word
/// ("z a l o", "v.i.b.e.r").
String _spaced(List<String> letters) => letters.join(r'[\s._\-*·]*');

// Zalo with digits for letters ("za1o", "zal0", "z@lo") and spaced out; run on
// the folded text.
final _zaloVariant = RegExp(
  '(?<![\\p{L}\\d])${_spaced(['z', '[a@4]', '[l1|!i]', '[o0]'])}(?![\\p{L}\\d])',
  caseSensitive: false,
  unicode: true,
);
// Other messaging apps named in the text, spelled out or spaced; reported as
// `social`.
final _messenger = RegExp(
  '(?<![\\p{L}\\d])(?:${['viber', 'telegram', 'whatsapp', 'wechat', 'skype', 'kakaotalk'].map((w) => _spaced(w.split(''))).join('|')})(?![\\p{L}\\d])',
  caseSensitive: false,
  unicode: true,
);
// Spelled-out "@" and "." of an e-mail or a link: "minh at gmail dot com",
// "minh(at)gmail(.)com", "minh a còng gmail chấm com". Only the e-mail and link
// checks read the result.
final _atWord = RegExp(
  r'\s*[(\[{<]\s*(?:at|@|a còng|acong)\s*[)\]}>]\s*|\s+(?:at|a còng|acong)\s+|\s*@\s*',
  caseSensitive: false,
  unicode: true,
);
final _dotWord = RegExp(
  r'\s*[(\[{<]\s*(?:dot|chấm|cham|\.)\s*[)\]}>]\s*|\s+(?:dot|chấm|cham|\.)\s+',
  caseSensitive: false,
  unicode: true,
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

final _formatOrMark = RegExp(r'[\p{Cf}\p{M}]', unicode: true);
final _nonAsciiDigit = RegExp(r'(?![0-9])\p{Nd}', unicode: true);
final _isNd = RegExp(r'^\p{Nd}$', unicode: true);
final _mark = RegExp(r'\p{M}', unicode: true);

/// The ASCII digit of a Unicode decimal digit: Nd digits come in contiguous
/// runs of ten from 0 to 9.
String _asciiDigit(Match m) {
  final cp = m[0]!.runes.first;
  var first = cp;
  while (first > 0 && _isNd.hasMatch(String.fromCharCode(first - 1))) {
    first -= 1;
  }
  return '${(cp - first) % 10}';
}

/// H3: NFKC, no invisible format characters or stray combining marks, ASCII
/// digits only. Same result as the server's `normaliseForContactCheck` for
/// everything the filter reads.
String normaliseForContactCheck(String text) =>
    _composeLatin(_compat(text))
        .replaceAll(_formatOrMark, '')
        .replaceAllMapped(_nonAsciiDigit, _asciiDigit);

/// Lower case, no diacritics (`đ` → `d`): for the messaging-app names.
String _fold(String text) {
  final out = StringBuffer();
  for (final cp in text.runes) {
    final nfd = _latin.decompose[cp];
    out.write(nfd == null ? String.fromCharCode(cp) : nfd[0]);
  }
  return out
      .toString()
      .replaceAll(_mark, '')
      .replaceAll(RegExp('[đĐ]'), 'd')
      .toLowerCase();
}

/// A price token is left in the text (so it is checked like any other digits)
/// when its digits look like a phone number: they start with 0, or there are
/// nine or more of them and the amount is not a round thousand
/// ("0912.345.678đ", "912.345.678đ"; "1.000.000.000₫" stays a price).
String _stripMoney(Match m) {
  final match = m[0]!;
  final digits = match.replaceAll(RegExp(r'\D'), '');
  final phoneLike =
      digits.startsWith('0') || (digits.length >= 9 && !digits.endsWith('000'));
  return phoneLike ? match : ' ';
}

final _digitsAfter = RegExp(r'^(?:[\s.\-()/,_]*\d)+');
final _phoneDigits = RegExp(r'^0\d{9,10}$');

/// A date is left in the text when, with the digits right after it, it spells
/// a phone number: ten or eleven digits starting with 0 ("09/12/34 56 78").
/// "02/09/2026 - 05/09/2026" stays a date.
String _stripDate(Match m) {
  final match = m[0]!;
  final after = _digitsAfter.firstMatch(m.input.substring(m.end))?[0] ?? '';
  final digits = (match + after).replaceAll(RegExp(r'\D'), '');
  return _phoneDigits.hasMatch(digits) ? match : ' ';
}

final _letters = RegExp(r'\p{L}+', unicode: true);
final _numberToken = RegExp(r'\d+');

/// Digit-only fallback (H3): between two letters, every number token that
/// starts with 0 or 84 is joined with the digits after it whatever separates
/// them ("0912|345|678", "0912 ~ 345 ~ 678").
String? _digitOnlyPhone(String text) {
  for (final segment in text.split(_letters)) {
    final tokens = [for (final m in _numberToken.allMatches(segment)) m[0]!];
    for (var i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      if (!token.startsWith('0') && !token.startsWith('84')) continue;
      final m = _digitsOnlyPhone.firstMatch(tokens.sublist(i).join());
      if (m != null) return m[0];
    }
  }
  return null;
}

ContactLeak? _detect(String text) {
  final n = normaliseForContactCheck(text);
  final t = n
      .replaceAllMapped(_money, _stripMoney)
      .replaceAllMapped(_dateDmy, _stripDate);
  final spelled = t.replaceAll(_atWord, '@').replaceAll(_dotWord, '.');
  if (_email.hasMatch(spelled)) return ContactLeak.email;
  if (_link.hasMatch(spelled)) return ContactLeak.link;
  if (_social.hasMatch(t)) return ContactLeak.social;
  final spoken = _normaliseSpoken(t);
  if (_phone.hasMatch(spoken) || _longDigits.hasMatch(spoken)) {
    return ContactLeak.phone;
  }
  if (_digitOnlyPhone(spoken) != null) return ContactLeak.phone;
  final folded = _fold(t);
  if (_zalo.hasMatch(t) || _zaloVariant.hasMatch(folded)) {
    return ContactLeak.zalo;
  }
  if (_messenger.hasMatch(folded)) return ContactLeak.social;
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

// ---------------------------------------------------------------------------
// NFKC, limited to what the filter reads.

/// Compatibility mappings whose result is ASCII ([_compatRuns],
/// [_compatMulti]); every other character is kept.
String _compat(String text) {
  final out = StringBuffer();
  for (final cp in text.runes) {
    out.write(_compatOf(cp) ?? String.fromCharCode(cp));
  }
  return out.toString();
}

String? _compatOf(int cp) {
  if (cp < 0xA0) return null;
  final multi = _compatMulti[cp];
  if (multi != null) return multi;
  for (var i = 0; i < _compatRuns.length; i += 3) {
    final start = _compatRuns[i];
    if (cp < start) return null;
    if (cp <= _compatRuns[i + 1]) {
      return String.fromCharCode(_compatRuns[i + 2] + cp - start);
    }
  }
  return null;
}

/// [_compatRunsTable] as flat (first, last, first result) triples.
final _compatRuns = [
  for (final run in _compatRunsTable.split(';'))
    for (final part in run.split(RegExp('[-:]'))) int.parse(part, radix: 16),
];

/// Canonical decompositions of the precomposed Latin letters and their inverse.
final _latin = () {
  final decompose = <int, String>{};
  final compose = <String, int>{};
  for (final entry in _latinDecompositions.split(';')) {
    final colon = entry.indexOf(':');
    final cp = int.parse(entry.substring(0, colon), radix: 16);
    final marks = entry.substring(colon + 2);
    final nfd = StringBuffer(entry[colon + 1]);
    for (var i = 0; i < marks.length; i += 3) {
      nfd.writeCharCode(int.parse(marks.substring(i, i + 3), radix: 16));
    }
    decompose[cp] = nfd.toString();
    compose[nfd.toString()] = cp;
  }
  return (decompose: decompose, compose: compose);
}();

bool _isLatinMark(int cp) => cp >= 0x300 && cp <= 0x36F;

/// Canonical combining class of the Latin marks (230 unless listed).
int _ccc(int cp) => switch (cp) {
  0x31B => 216,
  0x327 || 0x328 => 202,
  0x323 || 0x324 || 0x325 || 0x326 || 0x32D || 0x32E || 0x330 || 0x331 => 220,
  _ => 230,
};

/// Composes a Latin letter with the combining marks that follow it ("e" +
/// U+0302 + U+0301 → "ế"), as NFKC does; marks with no precomposed form stay
/// (and are removed later with the other \p{M}).
String _composeLatin(String text) {
  final runes = text.runes.toList();
  final out = StringBuffer();
  var i = 0;
  while (i < runes.length) {
    final cp = runes[i++];
    final isAsciiLetter =
        (cp >= 0x41 && cp <= 0x5A) || (cp >= 0x61 && cp <= 0x7A);
    final base = isAsciiLetter ? String.fromCharCode(cp) : _latin.decompose[cp];
    if (base == null || i >= runes.length || !_isLatinMark(runes[i])) {
      out.writeCharCode(cp);
      continue;
    }
    final marks = <int>[];
    while (i < runes.length && _isLatinMark(runes[i])) {
      marks.add(runes[i++]);
    }
    // Stable insertion sort into canonical order.
    for (var j = 1; j < marks.length; j++) {
      final mark = marks[j];
      var k = j - 1;
      while (k >= 0 && _ccc(marks[k]) > _ccc(mark)) {
        marks[k + 1] = marks[k];
        k--;
      }
      marks[k + 1] = mark;
    }
    var seq = base;
    final rest = StringBuffer();
    for (final mark in marks) {
      final next = seq + String.fromCharCode(mark);
      if (_latin.compose.containsKey(next)) {
        seq = next;
      } else {
        rest.writeCharCode(mark);
      }
    }
    final composed = _latin.compose[seq];
    out
      ..write(composed == null ? seq : String.fromCharCode(composed))
      ..write(rest);
  }
  return out.toString();
}

// Generated with Python's unicodedata (Unicode 15): for the compatibility
// blocks (Latin-1 punctuation, spacing modifiers, phonetic extensions, general
// punctuation, super/subscripts, letterlike symbols, number forms, enclosed
// alphanumerics, CJK space, ligatures, small forms, full-width forms,
// mathematical alphanumerics, enclosed alphanumeric supplement), every
// character whose NFKC is ASCII; Nd digits are left to the Nd step.
// _compatRunsTable holds `<first>-<last>:<first result>` hex runs for single
// characters, _compatMulti the longer results.
const _compatRunsTable =
    'A0-A0:20;AA-AA:61;B2-B3:32;B9-B9:31;BA-BA:6F;2B0-2B0:68;2B2-2B2:6A;2B3-2B3'
    ':72;2B7-2B7:77;2B8-2B8:79;2E1-2E1:6C;2E2-2E2:73;2E3-2E3:78;1D2C-1D2C:41;1D'
    '2E-1D2E:42;1D30-1D31:44;1D33-1D3A:47;1D3C-1D3C:4F;1D3E-1D3E:50;1D3F-1D3F:5'
    '2;1D40-1D41:54;1D42-1D42:57;1D43-1D43:61;1D47-1D47:62;1D48-1D49:64;1D4D-1D'
    '4D:67;1D4F-1D4F:6B;1D50-1D50:6D;1D52-1D52:6F;1D56-1D56:70;1D57-1D58:74;1D5'
    'B-1D5B:76;1D62-1D62:69;1D63-1D63:72;1D64-1D65:75;2000-2000:20;2001-2001:20'
    ';2002-2002:20;2003-2003:20;2004-2004:20;2005-2005:20;2006-2006:20;2007-200'
    '7:20;2008-2008:20;2009-2009:20;200A-200A:20;2024-2024:2E;202F-202F:20;205F'
    '-205F:20;2070-2070:30;2071-2071:69;2074-2079:34;207A-207A:2B;207C-207C:3D;'
    '207D-207E:28;207F-207F:6E;2080-2089:30;208A-208A:2B;208C-208C:3D;208D-208E'
    ':28;2090-2090:61;2091-2091:65;2092-2092:6F;2093-2093:78;2095-2095:68;2096-'
    '2099:6B;209A-209A:70;209B-209C:73;2102-2102:43;210A-210A:67;210B-210B:48;2'
    '10C-210C:48;210D-210D:48;210E-210E:68;2110-2110:49;2111-2111:49;2112-2112:'
    '4C;2113-2113:6C;2115-2115:4E;2119-211B:50;211C-211C:52;211D-211D:52;2124-2'
    '124:5A;2128-2128:5A;212A-212A:4B;212C-212D:42;212F-212F:65;2130-2131:45;21'
    '33-2133:4D;2134-2134:6F;2139-2139:69;2145-2145:44;2146-2147:64;2148-2149:6'
    '9;2160-2160:49;2164-2164:56;2169-2169:58;216C-216C:4C;216D-216E:43;216F-21'
    '6F:4D;2170-2170:69;2174-2174:76;2179-2179:78;217C-217C:6C;217D-217E:63;217'
    'F-217F:6D;2460-2468:31;24B6-24CF:41;24D0-24E9:61;24EA-24EA:30;3000-3000:20'
    ';FE50-FE50:2C;FE52-FE52:2E;FE54-FE54:3B;FE55-FE55:3A;FE56-FE56:3F;FE57-FE5'
    '7:21;FE59-FE5A:28;FE5B-FE5B:7B;FE5C-FE5C:7D;FE5F-FE5F:23;FE60-FE60:26;FE61'
    '-FE62:2A;FE63-FE63:2D;FE64-FE64:3C;FE65-FE65:3E;FE66-FE66:3D;FE68-FE68:5C;'
    'FE69-FE6A:24;FE6B-FE6B:40;FF01-FF0F:21;FF1A-FF5E:3A;1D400-1D419:41;1D41A-1'
    'D433:61;1D434-1D44D:41;1D44E-1D454:61;1D456-1D467:69;1D468-1D481:41;1D482-'
    '1D49B:61;1D49C-1D49C:41;1D49E-1D49F:43;1D4A2-1D4A2:47;1D4A5-1D4A6:4A;1D4A9'
    '-1D4AC:4E;1D4AE-1D4B5:53;1D4B6-1D4B9:61;1D4BB-1D4BB:66;1D4BD-1D4C3:68;1D4C'
    '5-1D4CF:70;1D4D0-1D4E9:41;1D4EA-1D503:61;1D504-1D505:41;1D507-1D50A:44;1D5'
    '0D-1D514:4A;1D516-1D51C:53;1D51E-1D537:61;1D538-1D539:41;1D53B-1D53E:44;1D'
    '540-1D544:49;1D546-1D546:4F;1D54A-1D550:53;1D552-1D56B:61;1D56C-1D585:41;1'
    'D586-1D59F:61;1D5A0-1D5B9:41;1D5BA-1D5D3:61;1D5D4-1D5ED:41;1D5EE-1D607:61;'
    '1D608-1D621:41;1D622-1D63B:61;1D63C-1D655:41;1D656-1D66F:61;1D670-1D689:41'
    ';1D68A-1D6A3:61;1F12B-1F12B:43;1F12C-1F12C:52;1F130-1F149:41';
const _compatMulti = <int, String>{
  0x2025: '..',
  0x2026: '...',
  0x203C: '!!',
  0x2047: '??',
  0x2048: '?!',
  0x2049: '!?',
  0x2100: 'a/c',
  0x2101: 'a/s',
  0x2105: 'c/o',
  0x2106: 'c/u',
  0x2116: 'No',
  0x2120: 'SM',
  0x2121: 'TEL',
  0x2122: 'TM',
  0x213B: 'FAX',
  0x2161: 'II',
  0x2162: 'III',
  0x2163: 'IV',
  0x2165: 'VI',
  0x2166: 'VII',
  0x2167: 'VIII',
  0x2168: 'IX',
  0x216A: 'XI',
  0x216B: 'XII',
  0x2171: 'ii',
  0x2172: 'iii',
  0x2173: 'iv',
  0x2175: 'vi',
  0x2176: 'vii',
  0x2177: 'viii',
  0x2178: 'ix',
  0x217A: 'xi',
  0x217B: 'xii',
  0x2469: '10',
  0x246A: '11',
  0x246B: '12',
  0x246C: '13',
  0x246D: '14',
  0x246E: '15',
  0x246F: '16',
  0x2470: '17',
  0x2471: '18',
  0x2472: '19',
  0x2473: '20',
  0x2474: '(1)',
  0x2475: '(2)',
  0x2476: '(3)',
  0x2477: '(4)',
  0x2478: '(5)',
  0x2479: '(6)',
  0x247A: '(7)',
  0x247B: '(8)',
  0x247C: '(9)',
  0x247D: '(10)',
  0x247E: '(11)',
  0x247F: '(12)',
  0x2480: '(13)',
  0x2481: '(14)',
  0x2482: '(15)',
  0x2483: '(16)',
  0x2484: '(17)',
  0x2485: '(18)',
  0x2486: '(19)',
  0x2487: '(20)',
  0x2488: '1.',
  0x2489: '2.',
  0x248A: '3.',
  0x248B: '4.',
  0x248C: '5.',
  0x248D: '6.',
  0x248E: '7.',
  0x248F: '8.',
  0x2490: '9.',
  0x2491: '10.',
  0x2492: '11.',
  0x2493: '12.',
  0x2494: '13.',
  0x2495: '14.',
  0x2496: '15.',
  0x2497: '16.',
  0x2498: '17.',
  0x2499: '18.',
  0x249A: '19.',
  0x249B: '20.',
  0x249C: '(a)',
  0x249D: '(b)',
  0x249E: '(c)',
  0x249F: '(d)',
  0x24A0: '(e)',
  0x24A1: '(f)',
  0x24A2: '(g)',
  0x24A3: '(h)',
  0x24A4: '(i)',
  0x24A5: '(j)',
  0x24A6: '(k)',
  0x24A7: '(l)',
  0x24A8: '(m)',
  0x24A9: '(n)',
  0x24AA: '(o)',
  0x24AB: '(p)',
  0x24AC: '(q)',
  0x24AD: '(r)',
  0x24AE: '(s)',
  0x24AF: '(t)',
  0x24B0: '(u)',
  0x24B1: '(v)',
  0x24B2: '(w)',
  0x24B3: '(x)',
  0x24B4: '(y)',
  0x24B5: '(z)',
  0xFB00: 'ff',
  0xFB01: 'fi',
  0xFB02: 'fl',
  0xFB03: 'ffi',
  0xFB04: 'ffl',
  0xFB05: 'st',
  0xFB06: 'st',
  0x1F100: '0.',
  0x1F101: '0,',
  0x1F102: '1,',
  0x1F103: '2,',
  0x1F104: '3,',
  0x1F105: '4,',
  0x1F106: '5,',
  0x1F107: '6,',
  0x1F108: '7,',
  0x1F109: '8,',
  0x1F10A: '9,',
  0x1F110: '(A)',
  0x1F111: '(B)',
  0x1F112: '(C)',
  0x1F113: '(D)',
  0x1F114: '(E)',
  0x1F115: '(F)',
  0x1F116: '(G)',
  0x1F117: '(H)',
  0x1F118: '(I)',
  0x1F119: '(J)',
  0x1F11A: '(K)',
  0x1F11B: '(L)',
  0x1F11C: '(M)',
  0x1F11D: '(N)',
  0x1F11E: '(O)',
  0x1F11F: '(P)',
  0x1F120: '(Q)',
  0x1F121: '(R)',
  0x1F122: '(S)',
  0x1F123: '(T)',
  0x1F124: '(U)',
  0x1F125: '(V)',
  0x1F126: '(W)',
  0x1F127: '(X)',
  0x1F128: '(Y)',
  0x1F129: '(Z)',
  0x1F12D: 'CD',
  0x1F12E: 'WZ',
  0x1F14A: 'HV',
  0x1F14B: 'MV',
  0x1F14C: 'SD',
  0x1F14D: 'SS',
  0x1F14E: 'PPV',
  0x1F14F: 'WC',
  0x1F16A: 'MC',
  0x1F16B: 'MD',
  0x1F16C: 'MR',
  0x1F190: 'DJ',
};
// _latinDecompositions: `<hex code point>:<base letter><marks as 3-hex-digit
// code points>`, `;`-separated, for U+00C0–U+024F and U+1E00–U+1EFF.
// ccc != 230 among the marks: 31B=216, 323=220, 324=220, 325=220, 326=220, 327=202, 328=202, 32D=220, 32E=220, 330=220, 331=220
const _latinDecompositions =
    'C0:A300;C1:A301;C2:A302;C3:A303;C4:A308;C5:A30A;C7:C327;C8:E300;C9:E301;CA'
    ':E302;CB:E308;CC:I300;CD:I301;CE:I302;CF:I308;D1:N303;D2:O300;D3:O301;D4:O'
    '302;D5:O303;D6:O308;D9:U300;DA:U301;DB:U302;DC:U308;DD:Y301;E0:a300;E1:a30'
    '1;E2:a302;E3:a303;E4:a308;E5:a30A;E7:c327;E8:e300;E9:e301;EA:e302;EB:e308;'
    'EC:i300;ED:i301;EE:i302;EF:i308;F1:n303;F2:o300;F3:o301;F4:o302;F5:o303;F6'
    ':o308;F9:u300;FA:u301;FB:u302;FC:u308;FD:y301;FF:y308;100:A304;101:a304;10'
    '2:A306;103:a306;104:A328;105:a328;106:C301;107:c301;108:C302;109:c302;10A:'
    'C307;10B:c307;10C:C30C;10D:c30C;10E:D30C;10F:d30C;112:E304;113:e304;114:E3'
    '06;115:e306;116:E307;117:e307;118:E328;119:e328;11A:E30C;11B:e30C;11C:G302'
    ';11D:g302;11E:G306;11F:g306;120:G307;121:g307;122:G327;123:g327;124:H302;1'
    '25:h302;128:I303;129:i303;12A:I304;12B:i304;12C:I306;12D:i306;12E:I328;12F'
    ':i328;130:I307;134:J302;135:j302;136:K327;137:k327;139:L301;13A:l301;13B:L'
    '327;13C:l327;13D:L30C;13E:l30C;143:N301;144:n301;145:N327;146:n327;147:N30'
    'C;148:n30C;14C:O304;14D:o304;14E:O306;14F:o306;150:O30B;151:o30B;154:R301;'
    '155:r301;156:R327;157:r327;158:R30C;159:r30C;15A:S301;15B:s301;15C:S302;15'
    'D:s302;15E:S327;15F:s327;160:S30C;161:s30C;162:T327;163:t327;164:T30C;165:'
    't30C;168:U303;169:u303;16A:U304;16B:u304;16C:U306;16D:u306;16E:U30A;16F:u3'
    '0A;170:U30B;171:u30B;172:U328;173:u328;174:W302;175:w302;176:Y302;177:y302'
    ';178:Y308;179:Z301;17A:z301;17B:Z307;17C:z307;17D:Z30C;17E:z30C;1A0:O31B;1'
    'A1:o31B;1AF:U31B;1B0:u31B;1CD:A30C;1CE:a30C;1CF:I30C;1D0:i30C;1D1:O30C;1D2'
    ':o30C;1D3:U30C;1D4:u30C;1D5:U308304;1D6:u308304;1D7:U308301;1D8:u308301;1D'
    '9:U30830C;1DA:u30830C;1DB:U308300;1DC:u308300;1DE:A308304;1DF:a308304;1E0:'
    'A307304;1E1:a307304;1E6:G30C;1E7:g30C;1E8:K30C;1E9:k30C;1EA:O328;1EB:o328;'
    '1EC:O328304;1ED:o328304;1F0:j30C;1F4:G301;1F5:g301;1F8:N300;1F9:n300;1FA:A'
    '30A301;1FB:a30A301;200:A30F;201:a30F;202:A311;203:a311;204:E30F;205:e30F;2'
    '06:E311;207:e311;208:I30F;209:i30F;20A:I311;20B:i311;20C:O30F;20D:o30F;20E'
    ':O311;20F:o311;210:R30F;211:r30F;212:R311;213:r311;214:U30F;215:u30F;216:U'
    '311;217:u311;218:S326;219:s326;21A:T326;21B:t326;21E:H30C;21F:h30C;226:A30'
    '7;227:a307;228:E327;229:e327;22A:O308304;22B:o308304;22C:O303304;22D:o3033'
    '04;22E:O307;22F:o307;230:O307304;231:o307304;232:Y304;233:y304;1E00:A325;1'
    'E01:a325;1E02:B307;1E03:b307;1E04:B323;1E05:b323;1E06:B331;1E07:b331;1E08:'
    'C327301;1E09:c327301;1E0A:D307;1E0B:d307;1E0C:D323;1E0D:d323;1E0E:D331;1E0'
    'F:d331;1E10:D327;1E11:d327;1E12:D32D;1E13:d32D;1E14:E304300;1E15:e304300;1'
    'E16:E304301;1E17:e304301;1E18:E32D;1E19:e32D;1E1A:E330;1E1B:e330;1E1C:E327'
    '306;1E1D:e327306;1E1E:F307;1E1F:f307;1E20:G304;1E21:g304;1E22:H307;1E23:h3'
    '07;1E24:H323;1E25:h323;1E26:H308;1E27:h308;1E28:H327;1E29:h327;1E2A:H32E;1'
    'E2B:h32E;1E2C:I330;1E2D:i330;1E2E:I308301;1E2F:i308301;1E30:K301;1E31:k301'
    ';1E32:K323;1E33:k323;1E34:K331;1E35:k331;1E36:L323;1E37:l323;1E38:L323304;'
    '1E39:l323304;1E3A:L331;1E3B:l331;1E3C:L32D;1E3D:l32D;1E3E:M301;1E3F:m301;1'
    'E40:M307;1E41:m307;1E42:M323;1E43:m323;1E44:N307;1E45:n307;1E46:N323;1E47:'
    'n323;1E48:N331;1E49:n331;1E4A:N32D;1E4B:n32D;1E4C:O303301;1E4D:o303301;1E4'
    'E:O303308;1E4F:o303308;1E50:O304300;1E51:o304300;1E52:O304301;1E53:o304301'
    ';1E54:P301;1E55:p301;1E56:P307;1E57:p307;1E58:R307;1E59:r307;1E5A:R323;1E5'
    'B:r323;1E5C:R323304;1E5D:r323304;1E5E:R331;1E5F:r331;1E60:S307;1E61:s307;1'
    'E62:S323;1E63:s323;1E64:S301307;1E65:s301307;1E66:S30C307;1E67:s30C307;1E6'
    '8:S323307;1E69:s323307;1E6A:T307;1E6B:t307;1E6C:T323;1E6D:t323;1E6E:T331;1'
    'E6F:t331;1E70:T32D;1E71:t32D;1E72:U324;1E73:u324;1E74:U330;1E75:u330;1E76:'
    'U32D;1E77:u32D;1E78:U303301;1E79:u303301;1E7A:U304308;1E7B:u304308;1E7C:V3'
    '03;1E7D:v303;1E7E:V323;1E7F:v323;1E80:W300;1E81:w300;1E82:W301;1E83:w301;1'
    'E84:W308;1E85:w308;1E86:W307;1E87:w307;1E88:W323;1E89:w323;1E8A:X307;1E8B:'
    'x307;1E8C:X308;1E8D:x308;1E8E:Y307;1E8F:y307;1E90:Z302;1E91:z302;1E92:Z323'
    ';1E93:z323;1E94:Z331;1E95:z331;1E96:h331;1E97:t308;1E98:w30A;1E99:y30A;1EA'
    '0:A323;1EA1:a323;1EA2:A309;1EA3:a309;1EA4:A302301;1EA5:a302301;1EA6:A30230'
    '0;1EA7:a302300;1EA8:A302309;1EA9:a302309;1EAA:A302303;1EAB:a302303;1EAC:A3'
    '23302;1EAD:a323302;1EAE:A306301;1EAF:a306301;1EB0:A306300;1EB1:a306300;1EB'
    '2:A306309;1EB3:a306309;1EB4:A306303;1EB5:a306303;1EB6:A323306;1EB7:a323306'
    ';1EB8:E323;1EB9:e323;1EBA:E309;1EBB:e309;1EBC:E303;1EBD:e303;1EBE:E302301;'
    '1EBF:e302301;1EC0:E302300;1EC1:e302300;1EC2:E302309;1EC3:e302309;1EC4:E302'
    '303;1EC5:e302303;1EC6:E323302;1EC7:e323302;1EC8:I309;1EC9:i309;1ECA:I323;1'
    'ECB:i323;1ECC:O323;1ECD:o323;1ECE:O309;1ECF:o309;1ED0:O302301;1ED1:o302301'
    ';1ED2:O302300;1ED3:o302300;1ED4:O302309;1ED5:o302309;1ED6:O302303;1ED7:o30'
    '2303;1ED8:O323302;1ED9:o323302;1EDA:O31B301;1EDB:o31B301;1EDC:O31B300;1EDD'
    ':o31B300;1EDE:O31B309;1EDF:o31B309;1EE0:O31B303;1EE1:o31B303;1EE2:O31B323;'
    '1EE3:o31B323;1EE4:U323;1EE5:u323;1EE6:U309;1EE7:u309;1EE8:U31B301;1EE9:u31'
    'B301;1EEA:U31B300;1EEB:u31B300;1EEC:U31B309;1EED:u31B309;1EEE:U31B303;1EEF'
    ':u31B303;1EF0:U31B323;1EF1:u31B323;1EF2:Y300;1EF3:y300;1EF4:Y323;1EF5:y323'
    ';1EF6:Y309;1EF7:y309;1EF8:Y303;1EF9:y303';
