import 'package:freezed_annotation/freezed_annotation.dart';

part 'studio_booking.freezed.dart';
part 'studio_booking.g.dart';

/// Whether the studio has named who shoots a studio booking (#136).
enum StudioAssignStatus { unassigned, assigned }

/// Why the customer may cancel a studio booking with a 100% refund
/// (Decision 12).
enum StudioFaultKind {
  @JsonValue('assign_overdue')
  assignOverdue('assign_overdue'),
  @JsonValue('change_declined')
  changeDeclined('change_declined'),
  @JsonValue('change_expired')
  changeExpired('change_expired'),
  @JsonValue('late_reassign')
  lateReassign('late_reassign');

  const StudioFaultKind(this.code);
  final String code;

  static StudioFaultKind? fromCode(Object? c) {
    for (final k in values) {
      if (k.code == c) return k;
    }
    return null;
  }
}

/// The customer's one request to change the assignee (S26.05).
enum ChangeRequestStatus { pending, reassigned, declined, expired }

/// One line of the assignment log; `assigneeKind` is `member` or (S27)
/// `collaborator`, whose entry carries the offer's expiry and its answer
/// (#151 Decision 3: never the fee).
@freezed
abstract class StudioAssignment with _$StudioAssignment {
  const factory StudioAssignment({
    required String assigneeId,
    @Default('member') String assigneeKind,
    required DateTime at,
    required String by,
    String? reason,
    @Default(false) bool late,

    /// S27: when a collaborator's offer lapses (6 h, capped by the deadline).
    DateTime? offerExpiresAt,
    DateTime? acceptedAt,
    DateTime? declinedAt,
  }) = _StudioAssignment;

  factory StudioAssignment.fromJson(Map<String, dynamic> json) =>
      _$StudioAssignmentFromJson(json);
}

@freezed
abstract class StudioChangeRequest with _$StudioChangeRequest {
  const factory StudioChangeRequest({
    required DateTime at,
    String? note,
    required DateTime respondBy,
    @Default(ChangeRequestStatus.pending) ChangeRequestStatus status,
    String? declineReason,
    DateTime? answeredAt,
  }) = _StudioChangeRequest;

  factory StudioChangeRequest.fromJson(Map<String, dynamic> json) =>
      _$StudioChangeRequestFromJson(json);
}

@freezed
abstract class StudioFault with _$StudioFault {
  const factory StudioFault({
    required StudioFaultKind kind,
    required DateTime at,
  }) = _StudioFault;

  factory StudioFault.fromJson(Map<String, dynamic> json) =>
      _$StudioFaultFromJson(json);
}

/// The studio part of a booking (`isStudio == true`); individual bookings
/// have none. The studio stays the booking's `photographerId`; the assignee
/// is who shoots.
@freezed
abstract class StudioBookingInfo with _$StudioBookingInfo {
  const StudioBookingInfo._();

  const factory StudioBookingInfo({
    /// Who shoots; kept after "Trả việc" until the studio reassigns. For a
    /// collaborator (S27) it is set at offer time, with [assigneeAccepted]
    /// false until they accept (`assignStatus` stays unassigned meanwhile).
    String? assigneeId,
    String? assigneeKind,
    @Default(false) bool assigneeAccepted,
    @Default(StudioAssignStatus.unassigned) StudioAssignStatus assignStatus,
    required DateTime assignDeadline,

    /// Set once by the sweep when the deadline passed unassigned; stays as
    /// history after a late assignment.
    @Default(false) bool assignOverdue,
    DateTime? assignedAt,
    @Default(<StudioAssignment>[]) List<StudioAssignment> assignments,

    /// Reminders the studio got (`h48`, `h26`), for "Đã nhắc … lúc …".
    @Default(<String>[]) List<String> remindersSent,
    StudioChangeRequest? changeRequest,
    StudioFault? studioFault,

    /// "Trả việc": when and why the assignee handed the job back.
    DateTime? returnedAt,
    String? returnReason,
  }) = _StudioBookingInfo;

  bool get isAssigned => assigneeId != null;
  bool get isReturned => returnedAt != null;

  /// S27: a collaborator holds an offer they have not accepted yet.
  bool get hasPendingOffer =>
      assigneeId != null && assigneeKind == 'collaborator' && !assigneeAccepted;

  /// The assignee who took the job (a pending collaborator is not one).
  String? get confirmedAssigneeId => hasPendingOffer ? null : assigneeId;

  /// The newest line of the assignment log.
  StudioAssignment? get lastAssignment =>
      assignments.isEmpty ? null : assignments.last;

  factory StudioBookingInfo.fromJson(Map<String, dynamic> json) =>
      _$StudioBookingInfoFromJson(json);
}
