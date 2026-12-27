// lib/features/staff/payouts/hold_payout_sheet.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_payout.dart';
import 'package:photobooking/data/staff/staff_payout_repository.dart';
import 'package:photobooking/features/staff/widgets/staff_error_text.dart';
import 'package:photobooking/features/staff/widgets/staff_reason_field.dart';
import 'package:photobooking/l10n/app_localizations.dart';

enum HoldPayoutOutcome {
  held,

  /// It could not be held any more: someone else was first, or it has moved on.
  changed,
}

/// S23.02-hold: why, then the red button. Null when it was closed.
Future<HoldPayoutOutcome?> showHoldPayoutSheet(
  BuildContext context,
  StaffPayout payout,
) => showAppSheet<HoldPayoutOutcome>(
  context,
  builder: (_) => ScreenCode(
    ScreenCodes.staffPayouts,
    label: 'hold',
    child: _HoldPayoutSheet(payout),
  ),
);

enum _Preset { name, fraud, dispute, other }

class _HoldPayoutSheet extends ConsumerStatefulWidget {
  const _HoldPayoutSheet(this.payout);

  final StaffPayout payout;

  @override
  ConsumerState<_HoldPayoutSheet> createState() => _HoldPayoutSheetState();
}

class _HoldPayoutSheetState extends ConsumerState<_HoldPayoutSheet> {
  final _reason = StaffReasonController();
  _Preset? _preset;
  bool _busy = false;
  StaffFailure? _failure;

  /// The key belongs to one reason: sending that again after a lost answer
  /// must not count as a second hold.
  String? _sentReason;
  String _key = '';

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  static String _name(_Preset preset, AppLocalizations l) => switch (preset) {
    _Preset.name => l.s2302_reasonName,
    _Preset.fraud => l.s2302_reasonFraud,
    _Preset.dispute => l.s2302_reasonDispute,
    _Preset.other => l.s2302_reasonOther,
  };

  static String _fill(_Preset? preset, AppLocalizations l) =>
      preset == null || preset == _Preset.other ? '' : _name(preset, l);

  /// Swaps the words of the last chip for those of [preset] and keeps what
  /// was typed after them.
  void _pick(_Preset preset) {
    final l = context.l10n;
    var typed = _reason.text;
    final before = _fill(_preset, l);
    if (before.isNotEmpty && typed.startsWith(before)) {
      typed = typed.substring(before.length).replaceFirst(RegExp(r'^\.'), '');
    }
    final text = [
      _fill(preset, l),
      typed.trim(),
    ].where((part) => part.isNotEmpty).join('. ');
    setState(() => _preset = preset);
    _reason.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _hold() async {
    if (_busy) return;
    final reason = _reason.reason;
    if (reason != _sentReason) {
      _sentReason = reason;
      _key = newUlid();
    }
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await ref
          .read(staffPayoutRepositoryProvider)
          .hold(widget.payout.id, reason: reason, idempotencyKey: _key);
      if (mounted) Navigator.of(context).pop(HoldPayoutOutcome.held);
    } on Object catch (e) {
      if (!mounted) return;
      final failure = await handleStaffFailure(ref, e);
      if (!mounted) return;
      switch (failure) {
        case StaffFailure.handledElsewhere || StaffFailure.notEligible:
          Navigator.of(context).pop(HoldPayoutOutcome.changed);
        case StaffFailure.locked || StaffFailure.lostRole:
          // StaffGate closes the sheet with the screen.
          return;
        case _:
          setState(() {
            _busy = false;
            _failure = failure;
          });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final amount = formatMoney(widget.payout.amount);
    final name = widget.payout.payeeName;
    return PopScope(
      canPop: !_busy,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // Dragging would close it before the answer arrives.
        onVerticalDragUpdate: _busy ? (_) {} : null,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            0,
            AppSpace.s4,
            AppSpace.s4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  name == null
                      ? l.s2302_holdTitleNoName(amount)
                      : l.s2302_holdTitle(amount, name),
                  style: theme.textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: AppSpace.s1),
              Text(l.s2302_holdBody, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpace.s2),
              Wrap(
                spacing: AppSpace.s2,
                children: [
                  for (final preset in _Preset.values)
                    AppChip(
                      key: Key('hold-reason-${preset.name}'),
                      label: _name(preset, l),
                      kind: AppChipKind.context,
                      selected: preset == _preset,
                      enabled: !_busy,
                      onChanged: (_) => _pick(preset),
                    ),
                ],
              ),
              const SizedBox(height: AppSpace.s3),
              StaffReasonField(controller: _reason, enabled: !_busy),
              if (_failure case final failure?) ...[
                const SizedBox(height: AppSpace.s2),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    staffFailureText(l, failure),
                    key: const Key('hold-error'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpace.s4),
              ValueListenableBuilder(
                valueListenable: _reason.valid,
                builder: (_, valid, _) => AppButton.danger(
                  l.s2302_hold,
                  key: const Key('hold-confirm'),
                  loading: _busy,
                  onPressed: valid ? () => unawaited(_hold()) : null,
                ),
              ),
              AppButton.text(
                l.actionCancel,
                onPressed: _busy ? null : () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
