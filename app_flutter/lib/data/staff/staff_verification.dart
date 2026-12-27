// lib/data/staff/staff_verification.dart
import 'package:flutter/foundation.dart' show immutable;

import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/staff/staff_json.dart';

/// The queues of S23.04 on the phone, by the server's `tab` code.
enum StaffVerificationTab {
  identity,
  business;

  String get code => name;
}

/// Someone waiting for a check: who and for how long. Papers, names on them
/// and business numbers are for the dashboard; when an answer carries one, it
/// is not read.
@immutable
class StaffVerification {
  const StaffVerification({
    required this.id,
    required this.providerType,
    required this.attempt,
    this.displayName,
    this.city,
    this.submittedAt,
    this.duplicate = false,
    this.late = false,
    this.lateHours = 0,
  });

  factory StaffVerification.fromJson(Object? json) {
    final j = StaffJson(json);
    final flags = j.list('flags', (flag) => flag);
    return StaffVerification(
      id: j.str('uid'),
      displayName: j.optStr('displayName'),
      providerType: ProviderType.fromCode(j.str('providerType')),
      city: j.optStr('city'),
      submittedAt: j.optTime('submittedAt'),
      attempt: j.integer('attempt'),
      duplicate: flags.contains('duplicate'),
      late: flags.contains('late'),
      lateHours: j.integer('lateHours'),
    );
  }

  final String id;

  /// The name on the profile.
  final String? displayName;
  final ProviderType providerType;
  final String? city;

  /// UTC.
  final DateTime? submittedAt;

  /// From 1.
  final int attempt;

  /// The same person seems to have another account.
  final bool duplicate;
  final bool late;

  /// Whole hours past the target of 24, so 0 in the first hour.
  final int lateHours;
}

@immutable
class StaffVerificationCounts {
  const StaffVerificationCounts({
    required this.identity,
    required this.business,
  });

  factory StaffVerificationCounts.fromJson(Object? json) {
    final j = StaffJson(json);
    return StaffVerificationCounts(
      identity: j.integer('identity'),
      business: j.integer('business'),
    );
  }

  final int identity;
  final int business;

  int of(StaffVerificationTab tab) => switch (tab) {
    StaffVerificationTab.identity => identity,
    StaffVerificationTab.business => business,
  };
}
