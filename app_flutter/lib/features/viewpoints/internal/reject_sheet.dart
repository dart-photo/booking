// lib/features/viewpoints/internal/reject_sheet.dart
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';

bool _valid(String raw) {
  try {
    validateRejectReason(raw);
    return true;
  } on ArgumentError {
    return false;
  }
}

/// S29.11-reject: the admin's reason for turning a viewpoint down. The red
/// "Từ chối" button stays disabled until the trimmed reason has 5 to 300
/// characters. Returns the trimmed reason, null when the admin backed out.
Future<String?> showRejectSheet(
  BuildContext context, {
  required String viewpointName,
  required String senderName,
}) async {
  final l = context.l10n;
  final reason = ValueNotifier<String>('');
  final valid = _ValidNotifier(reason);
  final ok = await showConfirmSheet(
    context,
    title: l.s2911_rejectTitle(viewpointName),
    body: l.s2911_rejectBody(senderName),
    content: _ReasonField(reason: reason),
    confirmLabel: l.s2911_reject,
    keepLabel: l.s2911_cancel,
    confirmEnabled: valid,
  );
  final text = reason.value;
  valid.detach();
  return ok && _valid(text) ? validateRejectReason(text) : null;
}

/// Whether the reason passes [validateRejectReason], for the sheet's button.
class _ValidNotifier extends ValueNotifier<bool> {
  _ValidNotifier(this._reason) : super(false) {
    _reason.addListener(_sync);
  }

  final ValueNotifier<String> _reason;

  void _sync() => value = _valid(_reason.value);

  void detach() => _reason.removeListener(_sync);
}

class _ReasonField extends StatefulWidget {
  const _ReasonField({required this.reason});

  final ValueNotifier<String> reason;

  @override
  State<_ReasonField> createState() => _ReasonFieldState();
}

class _ReasonFieldState extends State<_ReasonField> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  void _changed() {
    widget.reason.value = _controller.text;
    setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_changed)
      ..dispose();
    super.dispose();
  }

  void _fill(String text) {
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final chips = [
      l.s2911_reasonBlur,
      l.s2911_reasonPlace,
      l.s2911_reasonDuplicate,
      l.s2911_reasonFace,
      l.s2911_reasonText,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s1,
          children: [
            for (final c in chips)
              AppChip(
                key: Key('reject-chip-$c'),
                label: c,
                selected: _controller.text == c,
                kind: AppChipKind.context,
                onChanged: (_) => _fill(c),
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s3),
        TextField(
          key: const Key('reject-reason'),
          controller: _controller,
          minLines: 3,
          maxLines: 5,
          maxLength: ViewpointLimits.rejectReasonMax,
          maxLengthEnforcement: MaxLengthEnforcement.enforced,
          textInputAction: TextInputAction.newline,
          keyboardType: TextInputType.multiline,
          buildCounter: (
            context, {
            required currentLength,
            required isFocused,
            required maxLength,
          }) => null,
          decoration: InputDecoration(labelText: l.s2911_reasonLabel),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            l.s2911_reasonCount(_controller.text.length),
            key: const Key('reject-counter'),
            style: theme.textTheme.bodySmall,
          ),
        ),
      ],
    );
  }
}
