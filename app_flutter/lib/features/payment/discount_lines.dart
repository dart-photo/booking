// The contribution discount (be#202) as the customer sees it: the breakdown
// row, the S04.04 note and the sheet for a total that changed. The figures are
// the server's. Customer views only: a provider is never told about it.
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// "Giảm giá đóng góp điểm chụp −150.000₫"; empty without a discount.
List<MoneyLine> discountLines(AppLocalizations l, int? discountVnd) => [
  if (discountVnd != null && discountVnd > 0)
    MoneyLine(label: l.discountLine, vnd: -discountVnd),
];

/// S04.04, under the amount: "Đã giảm 150.000₫ nhờ đóng góp điểm chụp";
/// nothing without a discount.
class DiscountNote extends StatelessWidget {
  const DiscountNote({super.key, required this.discountVnd});

  final int? discountVnd;

  @override
  Widget build(BuildContext context) {
    final vnd = discountVnd ?? 0;
    if (vnd <= 0) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpace.s1),
      child: Text(
        context.l10n.payDiscountNote(formatMoney(vnd)),
        key: const Key('pay-discount-note'),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.brightness == Brightness.dark
              ? AppColorsDark.freeInk
              : AppColors.freeInk,
        ),
      ),
    );
  }
}

/// Shows the total the customer saw ([before]) next to the one the server now
/// asks for ([after]); true when they accept it.
Future<bool> confirmNewTotal(
  BuildContext context, {
  required int before,
  required int after,
}) {
  final l10n = context.l10n;
  return showConfirmSheet(
    context,
    title: l10n.totalChangedTitle,
    body: l10n.totalChangedBody,
    content: MoneyBreakdown(
      lines: [
        MoneyLine(label: l10n.totalChangedBefore, vnd: before),
        MoneyLine(
          label: l10n.totalChangedAfter,
          vnd: after,
          style: MoneyLineStyle.strong,
        ),
      ],
    ),
    confirmLabel: l10n.totalChangedAccept,
    keepLabel: l10n.totalChangedKeep,
    danger: false,
  );
}
