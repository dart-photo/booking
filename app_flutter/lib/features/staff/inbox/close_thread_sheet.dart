// lib/features/staff/inbox/close_thread_sheet.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_controller.dart';
import 'package:photobooking/features/staff/widgets/staff_failure_text.dart';
import 'package:photobooking/features/staff/widgets/staff_reason_field.dart';

/// Closes a help thread, with a reason only staff see. The sheet leaves when
/// the thread is closed, whoever closed it.
Future<void> showCloseThreadSheet(
  BuildContext context, {
  required StaffThreadKey thread,
}) => showAppSheet<void>(context, builder: (_) => _CloseSheet(thread: thread));

class _CloseSheet extends ConsumerStatefulWidget {
  const _CloseSheet({required this.thread});

  final StaffThreadKey thread;

  @override
  ConsumerState<_CloseSheet> createState() => _CloseSheetState();
}

class _CloseSheetState extends ConsumerState<_CloseSheet> {
  final _reason = StaffReasonController();
  String? _failure;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    setState(() => _failure = null);
    final error = await ref
        .read(staffThreadProvider(widget.thread).notifier)
        .close(_reason.reason);
    if (error == null || !mounted) return;
    final failure = await handleStaffFailure(ref, error);
    if (!mounted) return;
    setState(() => _failure = staffFailureText(context.l10n, failure));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final provider = staffThreadProvider(widget.thread);
    ref.listen(provider.select((s) => s.detail?.thread.open), (_, open) {
      if (open == false && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop();
      }
    });
    final state = ref.watch(provider);
    final problem = state.offline ? l.s23_offline : _failure;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        0,
        AppSpace.s4,
        AppSpace.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            header: true,
            child: Text(l.s2306_close, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpace.s2),
          Text(l.s2306_closeBody, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpace.s4),
          StaffReasonField(controller: _reason, enabled: !state.busy),
          if (problem != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s2),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  problem,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ),
          const SizedBox(height: AppSpace.s4),
          ValueListenableBuilder(
            valueListenable: _reason.valid,
            builder: (context, valid, _) => AppButton.danger(
              l.s2306_close,
              key: const Key('staff-close-confirm'),
              loading: state.busy,
              onPressed: valid && state.canWrite
                  ? () => unawaited(_close())
                  : null,
            ),
          ),
          const SizedBox(height: AppSpace.s2),
          AppButton.text(
            l.s2306_keep,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
