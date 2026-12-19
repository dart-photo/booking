// User-facing text for a failed job or quote call (be#30: never raw).
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/jobs/job_rules.dart';
import 'package:photobooking/l10n/app_localizations.dart';

String jobErrorText(Object error, AppLocalizations l) =>
    switch (jobErrorOf(error).code) {
      'network' => l.authErrorNetwork,
      'blocked' => l.bookingErrBlocked,
      'not_accepting_orders' => l.quoteNotAccepting,
      _ => errorMessage(error, l),
    };
