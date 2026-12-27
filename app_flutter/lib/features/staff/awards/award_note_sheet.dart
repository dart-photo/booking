// lib/features/staff/awards/award_note_sheet.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/features/staff/awards/staff_award_controller.dart';
import 'package:photobooking/features/staff/widgets/staff_failure_text.dart';
import 'package:photobooking/features/staff/widgets/staff_reason_field.dart';

/// Why an award is refused or sent back, for the photographer to read. The
/// sheet stays, with the text, until [send] moved on to the next award.
Future<void> showAwardNoteSheet(
  BuildContext context, {
  required String title,
  required Future<StaffAwardAnswer?> Function(String note) send,
}) => showAppSheet<void>(
  context,
  builder: (_) => _NoteSheet(title: title, send: send),
);

class _NoteSheet extends ConsumerStatefulWidget {
  const _NoteSheet({required this.title, required this.send});

  final String title;
  final Future<StaffAwardAnswer?> Function(String note) send;

  @override
  ConsumerState<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends ConsumerState<_NoteSheet> {
  final _note = StaffReasonController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    final answer = await widget.send(_note.reason);
    if (!mounted) return;
    if (answer != null && answer.outcome.movedOn) {
      Navigator.of(context).pop();
      return;
    }
    final l = context.l10n;
    String? problem;
    if (answer?.outcome == StaffAwardOutcome.notSent) {
      problem = l.s2307_notSent;
    } else if (answer?.error case final error?) {
      final failure = await handleStaffFailure(ref, error);
      // The sheet covers the banner of the screen.
      problem = failure == StaffFailure.offline
          ? l.s23_offline
          : staffFailureText(l, failure);
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _problem = problem;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final problem = _problem;
    return PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(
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
              child: Text(widget.title, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: AppSpace.s4),
            StaffReasonField(
              controller: _note,
              label: l.s2307_noteLabel,
              enabled: !_busy,
            ),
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
              valueListenable: _note.valid,
              builder: (context, valid, _) => AppButton.primary(
                l.s2307_send,
                key: const Key('staff-award-note-send'),
                loading: _busy,
                onPressed: valid && !_busy ? () => unawaited(_send()) : null,
              ),
            ),
            const SizedBox(height: AppSpace.s2),
            AppButton.text(
              l.s2307_cancel,
              onPressed: _busy ? null : () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}
