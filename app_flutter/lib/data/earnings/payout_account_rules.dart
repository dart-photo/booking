/// Input rules for the payout account form (S06.06). The limits come from the
/// API config (`GET /v1/config` `payoutAccount`, be#65); the holder-name fold
/// is the domain's algorithm (`payout_account.json` keeps both equal).
library;

import 'package:photobooking/data/config/app_config.dart';

part 'holder_name_fold.g.dart';

int get accountNumberMin => AppConfig.current.payoutAccount.accountNumberMin;
int get accountNumberMax => AppConfig.current.payoutAccount.accountNumberMax;
int get holderNameMin => AppConfig.current.payoutAccount.holderNameMin;
int get holderNameMax => AppConfig.current.payoutAccount.holderNameMax;

final _numberChars = RegExp(r'[ .-]');
final _digits = ConfigDerived<RegExp>((c) {
  final l = c.payoutAccount;
  return RegExp('^[0-9]{${l.accountNumberMin},${l.accountNumberMax}}\$');
});

/// Digits only after dropping spaces, dots and dashes; between
/// [accountNumberMin] and [accountNumberMax] of them (6-20 today), else null.
String? normalizeAccountNumber(String raw) {
  final digits = raw.replaceAll(_numberChars, '');
  return _digits.value.hasMatch(digits) ? digits : null;
}

/// Upper-case ASCII without diacritics, `Đ` to `D`, single spaces,
/// [holderNameMin]-[holderNameMax] (2-50 today) letters or spaces; else null.
/// Same result as the domain for every input: the non-ASCII folding comes from
/// the generated table in `holder_name_fold.g.dart`.
String? normalizeHolderName(String raw) {
  final b = StringBuffer();
  var lastSpace = true; // drops leading spaces
  for (final r in raw.runes) {
    String? piece;
    if (r < 0x80) {
      if ((r >= 0x41 && r <= 0x5A)) {
        piece = String.fromCharCode(r);
      } else if (r >= 0x61 && r <= 0x7A) {
        piece = String.fromCharCode(r - 32);
      } else if (r == 0x20 || (r >= 0x09 && r <= 0x0D)) {
        piece = ' ';
      } else {
        return null;
      }
    } else if (r >= 0x300 && r <= 0x36F) {
      continue;
    } else if (_holderSpaces.contains(r)) {
      piece = ' ';
    } else {
      piece = _holderFold[r];
      if (piece == null) return null;
    }
    if (piece == ' ') {
      if (lastSpace) continue;
      lastSpace = true;
    } else {
      lastSpace = false;
    }
    b.write(piece);
  }
  final out = b.toString().trimRight();
  if (out.length < holderNameMin || out.length > holderNameMax) return null;
  return out;
}

/// How the number is shown after saving; never more than the last 4 digits.
String maskedAccount(String last4) => '•••• $last4';
