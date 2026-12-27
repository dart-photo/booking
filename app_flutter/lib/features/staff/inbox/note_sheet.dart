// lib/features/staff/inbox/note_sheet.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_support.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_controller.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_text.dart';
import 'package:photobooking/features/staff/widgets/staff_failure_text.dart';

/// The internal notes of a thread. A sheet of its own, away from the reply
/// box, so that a note cannot be sent to the customer by mistake.
Future<void> showStaffNoteSheet(
  BuildContext context, {
  required StaffThreadKey thread,
  required String? myName,
}) => showAppSheet<void>(
  context,
  builder: (_) => _NoteSheet(thread: thread, myName: myName),
);

class _NoteSheet extends ConsumerStatefulWidget {
  const _NoteSheet({required this.thread, required this.myName});

  final StaffThreadKey thread;
  final String? myName;

  @override
  ConsumerState<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends ConsumerState<_NoteSheet> {
  final _text = TextEditingController();

  /// The note last sent: the same text goes again under the same id.
  ({String id, String body})? _attempt;
  bool _saving = false;
  String? _failure;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final body = _text.text.trim();
    final attempt = _attempt?.body == body
        ? _attempt!
        : (id: newUlid(), body: body);
    setState(() {
      _attempt = attempt;
      _saving = true;
      _failure = null;
    });
    final error = await ref
        .read(staffThreadProvider(widget.thread).notifier)
        .addNote(id: attempt.id, body: body, myName: widget.myName);
    if (!mounted) return;
    setState(() => _saving = false);
    if (error == null) return;
    final failure = await handleStaffFailure(ref, error);
    if (!mounted) return;
    setState(() => _failure = staffFailureText(context.l10n, failure));
  }

  /// The note is in the thread, by its answer or by a later read.
  void _onNotes(List<StaffNote> notes) {
    final attempt = _attempt;
    if (attempt == null || !notes.any((n) => n.id == attempt.id)) return;
    if (_text.text.trim() == attempt.body) _text.clear();
    setState(() {
      _attempt = null;
      _failure = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final provider = staffThreadProvider(widget.thread);
    ref.listen(
      provider.select((s) => s.detail?.notes),
      (_, notes) => _onNotes(notes ?? const []),
    );
    final state = ref.watch(provider);
    final now = ref.watch(clockProvider)();
    final notes = state.detail?.notes ?? const <StaffNote>[];
    final mayWrite = state.modeFor(widget.thread.uid) != StaffThreadMode.others;
    // Same yellow in both themes, unlike anything around the chat.
    const paper = AppColors.warningSubtle;
    const ink = AppColors.foreground;
    return SingleChildScrollView(
      key: const Key('staff-notes'),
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
            child: Text(l.s2306_notes, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: AppSpace.s1),
          Row(
            children: [
              AppIcon(
                AppIcons.visibilityOff,
                size: AppIconSize.sm,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Text(
                  l.s2306_notesHidden,
                  style: theme.textTheme.titleSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpace.s3),
          if (notes.isEmpty)
            Text(l.s2306_notesEmpty, style: theme.textTheme.bodyMedium),
          for (final note in notes)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpace.s2),
              child: DecoratedBox(
                key: Key('staff-note-${note.id}'),
                decoration: BoxDecoration(
                  color: paper,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(AppSpace.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note.body,
                        style: theme.textTheme.bodyMedium?.copyWith(color: ink),
                      ),
                      const SizedBox(height: AppSpace.s1),
                      Text(
                        l.s2306_noteBy(
                          note.authorName ?? l.s2306_colleague,
                          staffMessageTime(note.createdAt, now),
                        ),
                        style: theme.textTheme.bodySmall?.copyWith(color: ink),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          if (mayWrite) ...[
            const SizedBox(height: AppSpace.s2),
            ValueListenableBuilder(
              valueListenable: _text,
              builder: (context, value, _) {
                final length = value.text.trim().characters.length;
                final tooLong = length > staffMessageMax;
                final count = l.s23_reasonCount(length, staffMessageMax);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      key: const Key('staff-note-field'),
                      controller: _text,
                      enabled: !_saving,
                      minLines: 2,
                      maxLines: 5,
                      keyboardType: TextInputType.multiline,
                      textCapitalization: TextCapitalization.sentences,
                      // The keyboard must not remember what is written about
                      // a customer.
                      enableIMEPersonalizedLearning: false,
                      decoration: InputDecoration(
                        labelText: l.s2306_noteLabel,
                        alignLabelWithHint: true,
                        counterText: count,
                        errorText: tooLong
                            ? l.s23_reasonHelp(1, staffMessageMax)
                            : _failure,
                      ),
                    ),
                    if (state.offline)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpace.s2),
                        child: Text(
                          l.s23_offline,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    const SizedBox(height: AppSpace.s3),
                    AppButton.outline(
                      l.s2306_noteSave,
                      loading: _saving,
                      onPressed: length > 0 && !tooLong && state.canWrite
                          ? () => unawaited(_save())
                          : null,
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}
