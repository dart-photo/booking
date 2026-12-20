// lib/data/jobs/job_rules.dart
//
// Pure domain rules, calculations and error adapters for jobs and quotes.
import 'dart:io' show SocketException;

import 'package:photobooking/core/geo.dart';
import 'package:photobooking/core/text_fold.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/job_repository.dart';
import 'package:photobooking/data/jobs/quote.dart';

/// A domain or network error from a job callable or repository call.
class JobError implements Exception {
  const JobError(this.code, {this.field});
  final String code;
  final String? field;

  @override
  String toString() =>
      field != null ? 'JobError($code, field: $field)' : 'JobError($code)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JobError &&
          runtimeType == other.runtimeType &&
          code == other.code &&
          field == other.field;

  @override
  int get hashCode => Object.hash(code, field);
}

/// Turns any exception into a [JobError].
/// A [SocketException] becomes `network`.
JobError jobErrorOf(Object error) {
  if (error is JobError) {
    return error;
  }
  if (error is SocketException) {
    return const JobError('network');
  }
  return JobError(error.toString());
}

/// Exact integer split of a net amount into shoot and delivery milestones (50/50).
/// Remainder goes to delivery: shoot = floor(price * 50 / 100), delivery = price - shoot.
({int shoot, int delivery}) milestoneAmountsOf(int price) {
  if (price < 0) {
    throw ArgumentError.value(price, 'price', 'must be non-negative');
  }
  final shoot = (price * 50) ~/ 100;
  final delivery = price - shoot;
  return (shoot: shoot, delivery: delivery);
}

/// Computes the city name from an area name (e.g. "Quận 1, TP.HCM" -> "TP.HCM").
String cityOf(String areaName) {
  final parts = areaName.split(', ');
  final last = parts.last;
  return parts.length > 1 ? last.trim() : areaName.trim();
}

/// Normalizes a city/area string to [a-z0-9] after folding Vietnamese diacritics.
/// Matches the TS `cityKeyOf(s: string)`.
String cityKeyOf(String s) {
  final folded = foldVietnamese(s).toLowerCase();
  return folded.replaceAll(RegExp(r'[^a-z0-9]'), '');
}

enum BudgetFit { none, inBudget, over }

/// How a quote price compares to the customer's budget.
({BudgetFit fit, int over}) budgetFit(int price, JobBudget? budget) {
  if (budget == null) {
    return (fit: BudgetFit.none, over: 0);
  }
  if (price <= budget.max) {
    return (fit: BudgetFit.inBudget, over: 0);
  }
  return (fit: BudgetFit.over, over: price - budget.max);
}

/// Duration left until [Job.quoteDeadline], or null if already passed.
Duration? deadlineLeft(Job job, DateTime now) {
  if (!now.isBefore(job.quoteDeadline)) {
    return null;
  }
  return job.quoteDeadline.difference(now);
}

/// Pure function to assemble open jobs for photographer browsing (S16.02).
/// Tested directly in open_jobs_assembly_test.dart.
List<OpenJobItem> assembleOpenJobs({
  required List<JobMatch> matches,
  required List<JobInvite> invites,
  required List<Job> jobs,
  required PhotographerSummary me,
  required OpenJobsFilter filter,
  required DateTime now,
  double? myRadiusKm,
  ({double lat, double lng})? myCenter,
}) {
  // 1. Build map of loaded jobs
  final jobMap = <String, Job>{};
  for (final j in jobs) {
    jobMap[j.id] = j;
  }

  // 2. Build fit map & invite map from matches and invites
  final fitMap = <String, int>{};
  final inviteSet = <String>{};
  for (final m in matches) {
    fitMap[m.jobId] = m.fit;
  }
  for (final inv in invites) {
    fitMap[inv.jobId] = inv.fit;
    inviteSet.add(inv.jobId);
  }

  // 3. Assemble base candidate items based on mode
  List<OpenJobItem> items = [];

  if (filter.mode == OpenJobsMode.fit) {
    // Union of job IDs: invites first, then matches
    final seen = <String>{};
    final orderedIds = <String>[];
    for (final inv in invites) {
      if (seen.add(inv.jobId)) orderedIds.add(inv.jobId);
    }
    for (final m in matches) {
      if (seen.add(m.jobId)) orderedIds.add(m.jobId);
    }

    for (final id in orderedIds) {
      final job = jobMap[id];
      if (job == null) continue;
      items.add(OpenJobItem(
        job: job,
        fit: fitMap[job.id],
        invited: inviteSet.contains(job.id),
      ));
    }
  } else {
    // Near mode: from loaded jobs
    for (final job in jobs) {
      // If serviceArea.center exists, drop those farther than radiusKm
      if (myCenter != null && myRadiusKm != null) {
        final dist = haversineKm(
          myCenter.lat,
          myCenter.lng,
          job.area.lat,
          job.area.lng,
        );
        if (dist > myRadiusKm) {
          continue;
        }
      }
      items.add(OpenJobItem(
        job: job,
        fit: fitMap[job.id],
        invited: inviteSet.contains(job.id),
      ));
    }
  }

  // 4. Filter: drop jobs not open or past quoteDeadline
  items = items.where((item) {
    final j = item.job;
    if (j.status != JobStatus.open) return false;
    if (!now.isBefore(j.quoteDeadline)) return false;
    return true;
  }).toList();

  // 5. Sort: invited first, then fit desc (if fit mode)
  if (filter.mode == OpenJobsMode.fit) {
    items.sort((a, b) {
      if (a.invited != b.invited) {
        return a.invited ? -1 : 1;
      }
      final fitA = a.fit ?? 0;
      final fitB = b.fit ?? 0;
      return fitB.compareTo(fitA);
    });
  }

  // 6. Apply type rule of Decision 8:
  // - individual: artist-only kept with locked: true; studio-only dropped
  // - artist: all allowed (individual/artist)
  // - studio: artist-only dropped; individual-only/studio-only rules
  final myType = me.providerType;
  final filteredByType = <OpenJobItem>[];

  for (final item in items) {
    final allowed = item.job.allowedProviders;
    if (allowed == AllowedProviders.all) {
      filteredByType.add(item);
    } else if (allowed == AllowedProviders.artist) {
      if (myType == ProviderType.artist) {
        filteredByType.add(item);
      } else if (myType == ProviderType.individual) {
        filteredByType.add(OpenJobItem(
          job: item.job,
          fit: item.fit,
          invited: item.invited,
          locked: true,
        ));
      }
      // studio drops artist-only
    } else if (allowed == AllowedProviders.studio) {
      if (myType == ProviderType.studio) {
        filteredByType.add(item);
      }
      // individual and artist drop studio-only
    }
  }

  // 7. Client filters: specialtyId and budgetOnly
  return filteredByType.where((item) {
    if (filter.specialtyId != null && filter.specialtyId!.isNotEmpty) {
      if (item.job.specialtyId != filter.specialtyId) return false;
    }
    if (filter.budgetOnly) {
      if (item.job.budget == null) return false;
      final startingPrice = me.startingPriceVnd ?? 0;
      if (item.job.budget!.max < startingPrice) return false;
    }
    return true;
  }).toList();
}
