// lib/features/staff/widgets/staff_failure_text.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/data/staff/staff_error.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// What to tell the user about [failure]; null when the screen shows it
/// another way (the lock, Hồ sơ, the offline banner). [notEligible] is the
/// screen's own sentence.
String? staffFailureText(
  AppLocalizations l,
  StaffFailure failure, {
  String? notEligible,
}) => switch (failure) {
  StaffFailure.locked || StaffFailure.lostRole || StaffFailure.offline => null,
  StaffFailure.forbidden => l.s23_forbidden,
  StaffFailure.notEligible => notEligible ?? l.s23_handled,
  StaffFailure.handledElsewhere => l.s23_handled,
  StaffFailure.busy => l.s23_busy,
  StaffFailure.unknown => l.errorGeneric,
};

/// Deals with the [error] of an action, null for none, and says so in a
/// SnackBar when there is something to say.
Future<void> reportStaffFailure(
  BuildContext context,
  WidgetRef ref,
  Object? error, {
  String? notEligible,
}) async {
  if (error == null || !context.mounted) return;
  final failure = await handleStaffFailure(ref, error);
  if (!context.mounted) return;
  final text = staffFailureText(
    AppLocalizations.of(context),
    failure,
    notEligible: notEligible,
  );
  if (text == null) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}
