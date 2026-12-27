// lib/features/staff/payouts/staff_payout_text.dart
import 'package:photobooking/data/earnings/vn_banks.dart';
import 'package:photobooking/data/staff/staff_payout.dart';
import 'package:photobooking/features/staff/widgets/staff_item_view.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Why to look twice, most telling first.
List<String> staffPayoutFlags(AppLocalizations l, StaffPayout payout) => [
  if (payout.awaitingSecond) l.s2302_flagSecond,
  for (final flag in payout.flags)
    switch (flag) {
      StaffPayoutFlag.firstPayout => l.s2302_flagFirst,
      StaffPayoutFlag.nameReview => l.s2302_flagName,
      StaffPayoutFlag.repeatedFailure => l.s2302_flagFailures,
      StaffPayoutFlag.accountLocked => l.s2302_flagLocked,
    },
];

/// Bank and last four digits, all the app ever gets.
String? staffPayoutAccount(AppLocalizations l, StaffPayout payout) =>
    staffAccountText(l, switch (payout.bankCode) {
      final code? => bankByCode(code)?.shortName ?? code,
      null => null,
    }, payout.accountLast4);
