// lib/features/staff/widgets/staff_reason_field.dart
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';

/// Limits of a staff reason, counted like the server does: trimmed, in
/// characters as the reader sees them (a joined emoji is one).
const staffReasonMin = 5;
const staffReasonMax = 500;

/// The text of a [StaffReasonField]. Owned by the sheet and never saved as a
/// draft.
class StaffReasonController extends TextEditingController {
  StaffReasonController({super.text}) {
    _valid.value = _isValid;
    addListener(() => _valid.value = _isValid);
  }

  final _valid = ValueNotifier(false);

  /// What to send.
  String get reason => text.trim();
  int get length => reason.characters.length;
  bool get _isValid => length >= staffReasonMin && length <= staffReasonMax;

  /// Whether the confirm button may be on.
  ValueListenable<bool> get valid => _valid;

  @override
  void dispose() {
    _valid.dispose();
    super.dispose();
  }
}

/// Why staff refuse, take down, suspend, hold or close: 5 to 500 characters.
/// A longer text is kept and marked, not cut.
class StaffReasonField extends StatelessWidget {
  const StaffReasonField({
    super.key,
    required this.controller,
    this.label,
    this.enabled = true,
  });

  final StaffReasonController controller;

  /// "Lý do (chỉ nhân viên thấy)" by default; name the reader when the reason
  /// is sent to someone.
  final String? label;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final length = controller.length;
        final help = l.s23_reasonHelp(staffReasonMin, staffReasonMax);
        return TextField(
          controller: controller,
          enabled: enabled,
          minLines: 3,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          // The keyboard must not remember what is written about a customer.
          enableIMEPersonalizedLearning: false,
          decoration: InputDecoration(
            labelText: label ?? l.s23_reasonLabel,
            alignLabelWithHint: true,
            helperText: help,
            errorText: length > staffReasonMax ? help : null,
            counterText: l.s23_reasonCount(length, staffReasonMax),
            counterStyle: length > staffReasonMax
                ? theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  )
                : null,
          ),
        );
      },
    );
  }
}
