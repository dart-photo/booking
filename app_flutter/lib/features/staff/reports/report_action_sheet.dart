// lib/features/staff/reports/report_action_sheet.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/data/staff/staff_report.dart';
import 'package:photobooking/data/staff/staff_report_repository.dart';
import 'package:photobooking/features/staff/reports/report_labels.dart';
import 'package:photobooking/features/staff/widgets/staff_reason_field.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// How the sheet ended: what was done, or null when the report had already
/// been handled and nothing changed.
typedef ReportSheetResult = ({ReportAction? done});

/// S23.05-act: "Bỏ qua" when [dismiss], else the other actions of
/// [reportActionsOf]. Null when it was closed without a decision. [onOffline]
/// gets the error of a try that did not reach the server, and null once
/// another one did.
Future<ReportSheetResult?> showReportActionSheet(
  BuildContext context, {
  required StaffReportDetail detail,
  required bool dismiss,
  required ValueChanged<Object?> onOffline,
}) => showAppSheet<ReportSheetResult>(
  context,
  builder: (_) => _ReportActionSheet(
    detail: detail,
    actions: [
      for (final action in reportActionsOf(detail))
        if ((action == ReportAction.dismiss) == dismiss) action,
    ],
    onOffline: onOffline,
  ),
);

class _ReportActionSheet extends ConsumerStatefulWidget {
  const _ReportActionSheet({
    required this.detail,
    required this.actions,
    required this.onOffline,
  });

  final StaffReportDetail detail;

  /// Never empty; the mildest first.
  final List<ReportAction> actions;
  final ValueChanged<Object?> onOffline;

  @override
  ConsumerState<_ReportActionSheet> createState() => _ReportActionSheetState();
}

class _ReportActionSheetState extends ConsumerState<_ReportActionSheet> {
  final _note = StaffReasonController();
  late ReportAction _action = widget.actions.first;
  late ViolationReason? _reason = ViolationReason.fromCode(
    widget.detail.group.topReason,
  );
  bool _busy = false;
  String? _error;

  /// The last decision sent and its key. The same decision keeps the key, so
  /// a retry after a lost answer never decides twice; a changed one needs a
  /// new key.
  (ReportAction, ViolationReason?, String)? _sent;
  String _key = '';

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    final action = _action;
    final reason = action.locksOwner ? _reason : null;
    final decision = (action, reason, _note.reason);
    if (decision != _sent) {
      _sent = decision;
      _key = newUlid();
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final decided = await ref
          .read(staffReportRepositoryProvider)
          .decide(
            widget.detail.group.targetKey,
            action,
            reason: reason,
            note: _note.reason,
            idempotencyKey: _key,
          );
      if (mounted) _close(decided ? action : null);
    } on Object catch (e) {
      if (!mounted) return;
      // A lost role or session removes this sheet with its screen.
      final failure = await handleStaffFailure(ref, e);
      if (!mounted) return;
      widget.onOffline(failure == StaffFailure.offline ? e : null);
      final protected = _ownerProtected(e, action);
      if (failure == StaffFailure.handledElsewhere && !protected) {
        return _close(null);
      }
      setState(() {
        _busy = false;
        _error = _errorText(context.l10n, e, failure, protected: protected);
      });
    }
  }

  void _close(ReportAction? done) => Navigator.of(context).pop((done: done));

  /// The server refused because of who the owner is (staff, the user
  /// themselves, or an account locked for good), not because of the report.
  bool _ownerProtected(Object error, ReportAction action) {
    if (error is! ApiException || !action.locksOwner) return false;
    final owner = widget.detail.owner;
    return error.code == 'staff_forbidden' ||
        error.status == 409 &&
            (error.details?['reason'] != null ||
                owner != null && owner.locked && owner.lockedUntil == null);
  }

  static String _errorText(
    AppLocalizations l,
    Object error,
    StaffFailure failure, {
    required bool protected,
  }) => switch (failure) {
    StaffFailure.offline => l.s23_offline,
    _ when protected => l.s2305_accountDashboard,
    StaffFailure.forbidden => l.s23_forbidden,
    StaffFailure.notEligible => l.s23_notEligible,
    StaffFailure.busy => l.s23_busy,
    _ => errorMessage(error, l),
  };

  String? _describe(ReportAction action, AppLocalizations l) =>
      switch (action.lockDays) {
        final days? => l.s2305_lockBody(days),
        null => switch (widget.detail.group.type) {
          ReportTargetType.message => l.s2305_takedownMessage,
          ReportTargetType.post => l.s2305_takedownPost,
          ReportTargetType.job ||
          ReportTargetType.recruitPost => l.s2305_takedownListing,
          _ => null,
        },
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final group = widget.detail.group;
    final dismiss = _action == ReportAction.dismiss;
    final owner = widget.detail.owner?.name ?? group.ownerName;
    final label = reportActionLabel(_action, group.type, l);
    return PopScope(
      canPop: !_busy,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // While it sends, the sheet cannot be dragged away either.
        onVerticalDragUpdate: _busy ? (_) {} : null,
        child: ScreenCode(
          ScreenCodes.staffReports,
          label: 'act',
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              0,
              AppSpace.s4,
              AppSpace.s4,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    dismiss
                        ? l.s2305_dismissTitle
                        : owner == null
                        ? l.s2305_act
                        : l.s2305_actTitle(owner),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
                const SizedBox(height: AppSpace.s2),
                if (dismiss)
                  Text(l.s2305_dismissBody, style: theme.textTheme.bodySmall)
                else
                  for (final action in widget.actions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.s2),
                      child: AppOptionTile(
                        key: Key('report-action-${action.name}'),
                        label: reportActionLabel(action, group.type, l),
                        description: _describe(action, l),
                        selected: action == _action,
                        enabled: !_busy,
                        onTap: () => setState(() {
                          _action = action;
                          _error = null;
                        }),
                      ),
                    ),
                if (_action.locksOwner) ...[
                  const SizedBox(height: AppSpace.s1),
                  Semantics(
                    header: true,
                    child: Text(
                      l.s2305_lockReason,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Wrap(
                    spacing: AppSpace.s2,
                    children: [
                      for (final reason in ViolationReason.values)
                        AppChip(
                          key: Key('report-reason-${reason.name}'),
                          kind: AppChipKind.context,
                          label: violationReasonLabel(reason, l),
                          selected: reason == _reason,
                          enabled: !_busy,
                          onChanged: (_) => setState(() => _reason = reason),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpace.s3),
                StaffReasonField(controller: _note, enabled: !_busy),
                if (_error case final error?) ...[
                  const SizedBox(height: AppSpace.s2),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error,
                      key: const Key('report-act-error'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpace.s3),
                ValueListenableBuilder(
                  valueListenable: _note.valid,
                  builder: (context, valid, _) {
                    final ready =
                        valid && (!_action.locksOwner || _reason != null);
                    final send = ready ? () => unawaited(_send()) : null;
                    const key = Key('report-act-go');
                    return dismiss
                        ? AppButton.primary(
                            label,
                            key: key,
                            loading: _busy,
                            onPressed: send,
                          )
                        : AppButton.danger(
                            label,
                            key: key,
                            loading: _busy,
                            onPressed: send,
                          );
                  },
                ),
                AppButton.text(
                  l.s23_cancel,
                  onPressed: _busy ? null : () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
