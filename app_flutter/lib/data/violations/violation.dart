import 'package:flutter/foundation.dart';

/// Where the contact details were found (be#84).
enum ViolationSource { image, text }

enum ViolationStatus { active, voided }

enum AppealStatus { none, pending, upheld, voided }

/// One contact-info violation of the signed-in user (S20.03). [evidence] is
/// already masked by the server (`"09•• ••• 678"`); the app never sees the
/// full number.
@immutable
class ContactViolation {
  const ContactViolation({
    required this.id,
    required this.createdAt,
    required this.source,
    required this.kind,
    required this.evidence,
    required this.level,
    required this.status,
    required this.appealStatus,
    required this.appealDeadline,
  });

  final String id;
  final DateTime createdAt;
  final ViolationSource source;

  /// `phone`, `email`, `link`, `zalo`, `social` or `qr`.
  final String kind;
  final String evidence;

  /// 1..5 on the ladder: 1 reminder, 2 warning, 3 upload suspended, 4 orders
  /// paused (customers: upload suspended 7 days), 5 staff review.
  final int level;
  final ViolationStatus status;
  final AppealStatus appealStatus;
  final DateTime appealDeadline;

  bool get isVoided => status == ViolationStatus.voided;

  /// May still be appealed: active, never appealed, and inside the 14 days.
  bool canAppealAt(DateTime now) =>
      status == ViolationStatus.active &&
      appealStatus == AppealStatus.none &&
      now.isBefore(appealDeadline);
}

/// The penalties in force now; a null or past instant means none.
@immutable
class ViolationPenalties {
  const ViolationPenalties({this.uploadSuspendedUntil, this.ordersPausedUntil});

  final DateTime? uploadSuspendedUntil;
  final DateTime? ordersPausedUntil;

  static const none = ViolationPenalties();

  DateTime? uploadSuspendedAt(DateTime now) => _live(uploadSuspendedUntil, now);
  DateTime? ordersPausedAt(DateTime now) => _live(ordersPausedUntil, now);

  static DateTime? _live(DateTime? until, DateTime now) =>
      until != null && until.isAfter(now) ? until : null;
}

@immutable
class MyViolations {
  const MyViolations({
    this.items = const [],
    this.penalties = ViolationPenalties.none,
  });

  /// Newest first.
  final List<ContactViolation> items;
  final ViolationPenalties penalties;

  int get activeCount => items.where((v) => !v.isVoided).length;
}

/// Why an appeal was refused, by the server's error code.
enum AppealFailure { alreadyAppealed, deadlinePassed, notFound, other }

class AppealException implements Exception {
  const AppealException(this.failure);
  final AppealFailure failure;

  @override
  String toString() => 'AppealException($failure)';
}
