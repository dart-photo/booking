import 'dart:io' show SocketException;

import 'package:flutter_test/flutter_test.dart';

import 'package:photobooking/data/jobs/job_rules.dart';
import 'package:photobooking/features/jobs/job_errors.dart';
import 'package:photobooking/l10n/app_localizations_vi.dart';

void main() {
  final l = AppLocalizationsVi();

  test('known codes map to their text', () {
    expect(jobErrorText(const JobError('blocked'), l), l.bookingErrBlocked);
    expect(
      jobErrorText(const JobError('not_accepting_orders'), l),
      l.quoteNotAccepting,
    );
    expect(jobErrorText(const JobError('network'), l), l.authErrorNetwork);
    expect(jobErrorText(const SocketException('x'), l), l.authErrorNetwork);
  });

  test('unknown codes and raw errors never leak', () {
    expect(jobErrorText(const JobError('internal_db_failure'), l), l.errorGeneric);
    expect(jobErrorText(Exception('stack /srv/api/jobs.ts:12'), l), l.errorGeneric);
  });
}
