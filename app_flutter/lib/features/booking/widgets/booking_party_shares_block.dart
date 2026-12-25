// lib/features/booking/widgets/booking_party_shares_block.dart
// S05.02: per-party revenue shares ("Chia tiền theo bên") and partner line
// cancellation for customer or partner.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking.dart';
import 'package:photobooking/data/booking/booking_providers.dart';
import 'package:photobooking/data/booking/booking_repository.dart';
import 'package:photobooking/data/booking/booking_status.dart';
import 'package:photobooking/data/partner/partner_providers.dart';

/// Displays the per-party breakdown (`booking.shares`) on S05.02 and lets the
/// customer or partner cancel an active partner line before the shoot starts.
class BookingPartySharesBlock extends ConsumerWidget {
  const BookingPartySharesBlock({
    super.key,
    required this.booking,
    required this.role,
    this.viewerUid,
  });

  final Booking booking;
  final BookingRole role;
  final String? viewerUid;

  bool get _canCancelBeforeShoot =>
      booking.status == BookingStatus.requested ||
      booking.status == BookingStatus.accepted ||
      booking.status == BookingStatus.upcoming;

  String _partnerNameFor(BookingPartyShare share, String fallback) {
    for (final line in booking.addons) {
      if (line.partnerId == share.partyId && line.partnerName != null) {
        return line.partnerName!;
      }
    }
    return fallback;
  }

  Future<void> _confirmCancel(
    BuildContext context,
    WidgetRef ref,
    BookingPartyShare share,
    String partnerName,
  ) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    var refundAmount = 0;

    final confirmed = await showConfirmSheet(
      context,
      title: l10n.s0502_cancelPartnerTitle(partnerName),
      body: l10n.s0502_cancelPartnerBody,
      confirmLabel: l10n.s0502_cancelPartnerConfirm,
      keepLabel: l10n.appCalendar_choose == 'Chọn' ? 'Giữ lại' : 'Giữ lại',
      danger: true,
      onConfirm: () async {
        final res = await ref
            .read(partnerRepositoryProvider)
            .cancelPartnerLine(
              bookingId: booking.id,
              partnerId: share.partyId,
            );
        refundAmount = res.refundAmount;
      },
    );

    if (!confirmed || !context.mounted) return;
    ref.invalidate(bookingProvider(booking.id));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            refundAmount > 0
                ? l10n.s0502_cancelPartnerDone(formatMoney(refundAmount))
                : l10n.s0502_cancelPartnerDoneNoRefund,
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (booking.shares.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final secondary = dark
        ? AppColorsDark.foregroundSecondary
        : AppColors.foregroundSecondary;

    return Column(
      key: const Key('booking-party-shares-block'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.s0502_sharesTitle,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpace.s2),
        GlassCard(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.s3,
              vertical: AppSpace.s2,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (i, share) in booking.shares.indexed) ...[
                  if (i > 0) const Divider(height: AppSpace.s3),
                  _ShareRow(
                    share: share,
                    label: share.role == 'photographer'
                        ? (role == BookingRole.photographer
                              ? l10n.s0502_shareYou
                              : l10n.s0502_sharePhotographer)
                        : _partnerNameFor(
                            share,
                            l10n.s0502_sharePartnerFallback,
                          ),
                    statusText: share.status == 'cancelled'
                        ? l10n.s0502_shareCancelled
                        : l10n.s0502_shareActive,
                    statusColor: share.status == 'cancelled'
                        ? scheme.error
                        : secondary,
                    canCancel:
                        share.role == 'partner' &&
                        share.status == 'active' &&
                        _canCancelBeforeShoot &&
                        (viewerUid == booking.customerId ||
                            viewerUid == share.partyId),
                    cancelLabel: l10n.s0502_cancelPartnerLine,
                    onCancel: () => _confirmCancel(
                      context,
                      ref,
                      share,
                      _partnerNameFor(share, l10n.s0502_sharePartnerFallback),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.share,
    required this.label,
    required this.statusText,
    required this.statusColor,
    required this.canCancel,
    required this.cancelLabel,
    required this.onCancel,
  });

  final BookingPartyShare share;
  final String label;
  final String statusText;
  final Color statusColor;
  final bool canCancel;
  final String cancelLabel;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final cancelled = share.status == 'cancelled';
    return Column(
      key: Key('party-share-${share.partyId}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      decoration: cancelled ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    statusText,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: statusColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Text(
              formatMoney(share.amountVnd),
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
                decoration: cancelled ? TextDecoration.lineThrough : null,
              ),
            ),
          ],
        ),
        if (canCancel)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              key: Key('cancel-partner-share-${share.partyId}'),
              onPressed: onCancel,
              style: TextButton.styleFrom(
                foregroundColor: scheme.error,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s2,
                  vertical: AppSpace.s1,
                ),
                minimumSize: const Size(48, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(cancelLabel),
            ),
          ),
      ],
    );
  }
}
