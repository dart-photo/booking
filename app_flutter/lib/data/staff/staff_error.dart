// lib/data/staff/staff_error.dart
import 'dart:async' show TimeoutException;
import 'dart:io' show SocketException;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/back_office_access.dart';

/// What a failed staff call means for the screen (the error table of #444).
enum StaffFailure {
  /// The server wants the second factor again: S23.09-locked.
  locked,

  /// No back-office role any more: back to Hồ sơ.
  lostRole,

  /// Still staff, but not allowed to do this.
  forbidden,

  /// The item is not in a state for this; each screen has its own sentence.
  notEligible,

  /// Someone else was first, or the item is gone: "Vừa được xử lý".
  handledElsewhere,

  /// Too many requests: try again later, what was typed stays.
  busy,

  /// The server was not reached: what is on screen stays, writes are off.
  offline,
  unknown,
}

/// Reads one error on its own. It never answers [StaffFailure.lostRole]: only
/// the server can tell a lost role from a refused action, see
/// [handleStaffFailure].
StaffFailure staffFailureOf(Object error) => switch (error) {
  ApiException(code: 'mfa_required') ||
  ApiException(status: 401) => StaffFailure.locked,
  ApiException(code: 'staff_forbidden') => StaffFailure.forbidden,
  ApiException(code: 'not_eligible') => StaffFailure.notEligible,
  ApiException(code: 'conflict' || 'not_found') =>
    StaffFailure.handledElsewhere,
  ApiException(code: 'resource_exhausted') ||
  ApiException(status: 429) => StaffFailure.busy,
  ApiException(code: ApiException.network) ||
  SocketException() ||
  TimeoutException() => StaffFailure.offline,
  _ => StaffFailure.unknown,
};

/// The one place that acts on what a failure says about the user's access.
/// Every staff screen and sheet passes its errors here, from a load or an
/// action, and deals only with the answer that is left:
///
/// * [StaffFailure.locked]: the back office locks at once, `StaffGate` removes
///   the screen and everything it held;
/// * `staff_forbidden`: the role is asked again. [StaffFailure.lostRole] when
///   it is gone (`StaffGate` leaves to Hồ sơ), else [StaffFailure.forbidden].
Future<StaffFailure> handleStaffFailure(WidgetRef ref, Object error) async {
  final failure = staffFailureOf(error);
  switch (failure) {
    case StaffFailure.locked:
      lockBackOffice(ref);
      return failure;
    case StaffFailure.forbidden:
      return switch (await refreshBackOfficeAccess(ref)) {
        BackOfficeNone() => StaffFailure.lostRole,
        BackOfficeLocked() => StaffFailure.locked,
        BackOfficeUnavailable() => StaffFailure.offline,
        BackOfficeOpen() => failure,
      };
    case _:
      return failure;
  }
}
