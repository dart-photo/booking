// lib/features/staff/widgets/staff_error_text.dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/l10n/app_localizations.dart';

String staffFailureText(AppLocalizations l, StaffFailure failure) =>
    switch (failure) {
      StaffFailure.offline => l.s23_offline,
      StaffFailure.busy => l.s23_busy,
      StaffFailure.handledElsewhere ||
      StaffFailure.notEligible => l.s23_handled,
      StaffFailure.forbidden ||
      StaffFailure.lostRole ||
      StaffFailure.locked => l.s23_forbidden,
      StaffFailure.unknown => l.errorGeneric,
    };

/// Runs a pull to refresh. The banner speaks for offline and the gate for a
/// lost access; any other failure is said once here.
Future<void> staffRefresh(
  BuildContext context,
  Future<Object?> Function() read,
) async {
  try {
    await read();
  } on Object catch (e) {
    final failure = staffFailureOf(e);
    if (!context.mounted ||
        failure == StaffFailure.offline ||
        failure == StaffFailure.locked) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(staffFailureText(context.l10n, failure))),
    );
  }
}

/// A staff list or item that could not be read at all. An item that is gone
/// has nothing to retry.
class StaffLoadError extends StatelessWidget {
  const StaffLoadError({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = staffFailureOf(error);
    return Center(
      child: SingleChildScrollView(
        child: ErrorState(
          message: staffFailureText(context.l10n, failure),
          onRetry: failure == StaffFailure.handledElsewhere ? null : onRetry,
        ),
      ),
    );
  }
}
