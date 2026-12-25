// lib/features/viewpoints/internal/capture_form.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';
import 'package:photobooking/features/viewpoints/internal/capture_controller.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// S29.09-more: name, description, best times and months, ticket, access
/// note, the privacy line and the two buttons.
class CaptureForm extends ConsumerStatefulWidget {
  const CaptureForm({super.key, required this.args, required this.onSave});

  final CaptureArgs args;

  /// "Lưu nháp" (false) or "Gửi duyệt" (true).
  final ValueChanged<bool> onSave;

  @override
  ConsumerState<CaptureForm> createState() => _CaptureFormState();
}

class _CaptureFormState extends ConsumerState<CaptureForm> {
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _access;

  @override
  void initState() {
    super.initState();
    // Shown once the capture is loaded, so an edit starts with its values.
    final s = ref.read(captureControllerProvider(widget.args));
    _name = TextEditingController(text: s.name);
    _description = TextEditingController(text: s.description);
    _access = TextEditingController(text: s.accessNote);
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _access.dispose();
    super.dispose();
  }

  String? _error(
    AppLocalizations l,
    CaptureState s, {
    required DraftIssue length,
    required DraftIssue contact,
    required String lengthText,
    bool needsText = false,
    String value = '',
  }) {
    if (s.issues.contains(contact)) return l.s2909_errContact;
    if (s.issues.contains(length) &&
        (!needsText || s.attempted || value.trim().isNotEmpty)) {
      return lengthText;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final s = ref.watch(captureControllerProvider(widget.args));
    final c = ref.read(captureControllerProvider(widget.args).notifier);
    final enabled = !s.locked;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const Key('field-name'),
          controller: _name,
          enabled: enabled,
          onChanged: c.setName,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelText: l.s2909_name,
            errorText: _error(
              l,
              s,
              length: DraftIssue.nameLength,
              contact: DraftIssue.contactInName,
              lengthText: l.s2909_errName,
              needsText: true,
              value: s.name,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s3),
        TextField(
          key: const Key('field-description'),
          controller: _description,
          enabled: enabled,
          onChanged: c.setDescription,
          minLines: 3,
          maxLines: 6,
          decoration: InputDecoration(
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelText: l.s2909_description,
            errorText: _error(
              l,
              s,
              length: DraftIssue.descriptionLength,
              contact: DraftIssue.contactInDescription,
              lengthText: l.s2909_errDescription,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s3),
        Text(l.s2909_bestTimes, style: theme.textTheme.bodySmall),
        const SizedBox(height: AppSpace.s1),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s1,
          children: [
            for (final t in BestTime.values)
              AppChip(
                key: Key('time-${t.name}'),
                label: bestTimeLabel(l, t),
                selected: s.bestTimes.contains(t),
                onChanged: enabled ? (_) => c.toggleBestTime(t) : (_) {},
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s3),
        Text.rich(
          TextSpan(
            text: l.s2909_months,
            children: [
              const TextSpan(text: ' '),
              TextSpan(
                text: l.s2909_monthsHint,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          style: theme.textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpace.s1),
        Wrap(
          spacing: AppSpace.s2,
          runSpacing: AppSpace.s2,
          children: [
            for (var m = 1; m <= 12; m++)
              _Month(
                m,
                selected: s.bestMonths.contains(m),
                onTap: enabled ? () => c.toggleMonth(m) : null,
              ),
          ],
        ),
        const SizedBox(height: AppSpace.s3),
        SwitchListTile(
          key: const Key('switch-ticket'),
          contentPadding: EdgeInsets.zero,
          title: Text(l.s2909_ticket, style: theme.textTheme.bodyMedium),
          value: s.needsTicket,
          onChanged: enabled ? c.setNeedsTicket : null,
        ),
        TextField(
          key: const Key('field-access'),
          controller: _access,
          enabled: enabled,
          onChanged: c.setAccessNote,
          decoration: InputDecoration(
            floatingLabelBehavior: FloatingLabelBehavior.always,
            labelText: l.s2909_access,
            hintText: l.s2909_accessHint,
            errorText: _error(
              l,
              s,
              length: DraftIssue.accessNoteLength,
              contact: DraftIssue.contactInAccessNote,
              lengthText: l.s2909_errAccess,
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s3),
        Row(
          key: const Key('privacy-note'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppIcon(AppIcons.visibilityOff, size: AppSpace.s4),
            const SizedBox(width: AppSpace.s1),
            Expanded(
              child: Text(
                l.s2909_privacy,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpace.s4),
        Row(
          children: [
            SizedBox(
              width: AppSpace.s16 * 2,
              child: AppButton.outline(
                l.s2909_saveDraft,
                key: const Key('save-draft'),
                size: AppButtonSize.small,
                onPressed: s.saving || s.locked || s.point == null
                    ? null
                    : () => widget.onSave(false),
              ),
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: AppButton.primary(
                l.s2909_submit,
                key: const Key('submit'),
                size: AppButtonSize.small,
                loading: s.saving,
                onPressed: s.canSubmit ? () => widget.onSave(true) : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Month extends StatelessWidget {
  const _Month(this.month, {required this.selected, required this.onTap});

  final int month;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      checked: selected,
      label: '$month',
      child: InkResponse(
        key: Key('month-$month'),
        onTap: onTap,
        radius: AppSpace.s6,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: AppSpace.s12,
            minHeight: AppSpace.s12,
          ),
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? scheme.primary : Colors.transparent,
                border: Border.all(
                  color: selected ? scheme.primary : scheme.outlineVariant,
                ),
              ),
              child: SizedBox(
                width: AppSpace.s8,
                height: AppSpace.s8,
                child: Center(
                  child: Text(
                    '$month',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
