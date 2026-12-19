// lib/features/payment/fake_transfer_sheet.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/payments_mode.dart';
import 'package:photobooking/data/payments/payments_repository.dart';

/// S04.04's "Giả lập chuyển khoản" text button: opens [FakeTransferSheet] on
/// debug/profile test builds; draws nothing in release builds or when real
/// payments are on.
class FakeTransferButton extends ConsumerWidget {
  const FakeTransferButton({super.key, required this.paymentId});

  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // const: in release builds this returns before FakeTransferSheet is
    // referenced, so the sheet is tree-shaken out (be#25; CI checks it).
    if (!kFakePaymentsAllowed) return const SizedBox.shrink();
    if (ref.watch(realPaymentsProvider)) return const SizedBox.shrink();
    return AppButton.text(
      context.l10n.fakeTransferOpen,
      size: AppButtonSize.small,
      onPressed: () => showAppSheet<void>(
        context,
        builder: (_) => FakeTransferSheet(paymentId: paymentId),
      ),
    );
  }
}

/// Test-only sheet that makes the fake bank send one of four transfers to a
/// payment: exact, short, over, or with content that matches nothing. The
/// server decides what each one does; this screen only watches the subject.
class FakeTransferSheet extends ConsumerStatefulWidget {
  const FakeTransferSheet({super.key, required this.paymentId});

  final String paymentId;

  @override
  ConsumerState<FakeTransferSheet> createState() => _FakeTransferSheetState();
}

class _FakeTransferSheetState extends ConsumerState<FakeTransferSheet> {
  FakeTransferKind? _sending;

  Future<void> _send(FakeTransferKind kind) async {
    if (_sending != null) return;
    setState(() => _sending = kind);
    try {
      await ref
          .read(paymentsRepositoryProvider)
          .confirmFake(widget.paymentId, kind: kind);
    } catch (_) {
      // Ignored here: S04.04 shows the real status.
    } finally {
      if (mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final busy = _sending != null;

    Widget outline(String label, FakeTransferKind kind) => Padding(
      padding: const EdgeInsets.only(top: AppSpace.s2),
      child: AppButton.outline(
        label,
        loading: _sending == kind,
        onPressed: busy ? null : () => _send(kind),
      ),
    );

    return Padding(
      padding: const EdgeInsets.all(AppSpace.s4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.fakeTransferTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(
            l10n.fakePayBody,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpace.s4),
          AppButton.primary(
            l10n.fakeTransferExact,
            loading: _sending == FakeTransferKind.exact,
            onPressed: busy ? null : () => _send(FakeTransferKind.exact),
          ),
          outline(l10n.fakeTransferUnder, FakeTransferKind.under),
          outline(l10n.fakeTransferOver, FakeTransferKind.over),
          outline(l10n.fakeTransferWrong, FakeTransferKind.wrongContent),
        ],
      ),
    );
  }
}
