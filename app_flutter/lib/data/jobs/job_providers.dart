// lib/data/jobs/job_providers.dart
//
// Riverpod providers for jobs, open jobs, quotes and drafts.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/jobs/http_job_repository.dart';
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/job_repository.dart';
import 'package:photobooking/data/jobs/job_rules.dart';
import 'package:photobooking/data/jobs/quote.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/prefs/shared_preferences_provider.dart';

/// Rebuilt when the signed-in user changes, so own-data streams follow it.
/// The jobs ride on the instant cluster's code (#57): one code per cluster.
final jobRepositoryProvider = Provider<JobRepository>((ref) {
  return HttpJobRepository(
    api: ref.watch(apiClientProvider),
    uid: ref.watch(authStateProvider).value?.uid,
    mediaUploader: ref.watch(mediaUploaderProvider),
    channel: ref.watch(realtimeChannelProvider),
  );
});

/// Watches the customer's active and past jobs.
final myJobsProvider = StreamProvider.autoDispose<List<Job>>((ref) {
  final repo = ref.watch(jobRepositoryProvider);
  return repo.watchMyJobs();
});

/// Watches a single job by id.
final jobProvider = StreamProvider.autoDispose.family<Job?, String>((
  ref,
  jobId,
) {
  final repo = ref.watch(jobRepositoryProvider);
  return repo.watchJob(jobId);
});

/// Watches all quotes on a job.
final jobQuotesProvider = StreamProvider.autoDispose
    .family<List<Quote>, String>((ref, jobId) {
      final repo = ref.watch(jobRepositoryProvider);
      return repo.watchQuotes(jobId);
    });

enum QuoteSort { fit, price, rating, saved }

class QuotesSortController extends Notifier<QuoteSort> {
  QuotesSortController(this.jobId);
  final String jobId;

  @override
  QuoteSort build() => QuoteSort.fit;

  void setSort(QuoteSort sort) => state = sort;
}

final quotesSortProvider = NotifierProvider.autoDispose
    .family<QuotesSortController, QuoteSort, String>(QuotesSortController.new);

class SavedQuotesController extends Notifier<Set<String>> {
  SavedQuotesController(this.jobId);
  final String jobId;

  String get _key => 'savedQuotes:$jobId';

  @override
  Set<String> build() {
    try {
      final prefs = ref.watch(sharedPreferencesProvider);
      final list = prefs.getStringList(_key);
      return list?.toSet() ?? <String>{};
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> toggle(String quoteId) async {
    final next = Set<String>.from(state);
    if (next.contains(quoteId)) {
      next.remove(quoteId);
    } else {
      next.add(quoteId);
    }
    state = next;
    try {
      final prefs = ref.read(sharedPreferencesProvider);
      await prefs.setStringList(_key, next.toList());
    } catch (_) {}
  }
}

final savedQuotesProvider = NotifierProvider.autoDispose
    .family<SavedQuotesController, Set<String>, String>(
      SavedQuotesController.new,
    );

/// Quotes on a job sorted according to the current [quotesSortProvider] selection.
final sortedQuotesProvider = Provider.autoDispose.family<List<Quote>, String>((
  ref,
  jobId,
) {
  final quotes = ref.watch(jobQuotesProvider(jobId)).value ?? const [];
  final sort = ref.watch(quotesSortProvider(jobId));
  final saved = ref.watch(savedQuotesProvider(jobId));

  DateTime now;
  try {
    now = ref.watch(clockProvider)();
  } catch (_) {
    now = DateTime.now().toUtc();
  }

  // Filter out:
  // 1. declined quotes (not listed)
  // 2. withdrawn quotes older than 24 hours
  final filtered = quotes.where((q) {
    if (q.status == QuoteStatus.declined) return false;
    if (q.status == QuoteStatus.withdrawn) {
      final withdrawnAt = q.withdrawnAt ?? q.updatedAt;
      final age = now.difference(withdrawnAt);
      if (age >= const Duration(hours: 24)) {
        return false;
      }
    }
    return true;
  });

  var list = List<Quote>.from(filtered);

  switch (sort) {
    case QuoteSort.fit:
      list.sort((a, b) {
        final fitComp = b.fit.compareTo(a.fit);
        if (fitComp != 0) return fitComp;
        // invited first on ties
        if (a.invited != b.invited) {
          return a.invited ? -1 : 1;
        }
        return a.id.compareTo(b.id);
      });
      break;
    case QuoteSort.price:
      list.sort((a, b) => a.terms.price.compareTo(b.terms.price));
      break;
    case QuoteSort.rating:
      // Smoothed score: (reviewCount * score + 10 * 0.6) / (reviewCount + 10)
      double smoothedScore(Quote q) {
        final rc = q.photographer.reviewCount;
        final sc = q.photographer.score;
        return (rc * sc + 10 * 0.6) / (rc + 10);
      }
      list.sort((a, b) {
        final scoreComp = smoothedScore(b).compareTo(smoothedScore(a));
        if (scoreComp != 0) return scoreComp;
        return b.photographer.reviewCount.compareTo(a.photographer.reviewCount);
      });
      break;
    case QuoteSort.saved:
      list.sort((a, b) {
        final aSaved = saved.contains(a.id);
        final bSaved = saved.contains(b.id);
        if (aSaved != bSaved) {
          return aSaved ? -1 : 1;
        }
        return b.fit.compareTo(a.fit);
      });
      break;
  }

  if (sort == QuoteSort.saved) {
    list = list.where((q) => saved.contains(q.id)).toList();
  }

  return list;
});

/// A 403 from `GET /v1/jobs` means the photographer does not accept orders
/// yet (be#19); it is final, so the tab shows the S21 prompt at once instead
/// of a retrying skeleton. Any other error retries like
/// [ProviderContainer.defaultRetry].
Duration? openJobsRetry(int retryCount, Object error) {
  if (jobErrorOf(error).code == 'permission_denied') {
    return null;
  }
  return ProviderContainer.defaultRetry(retryCount, error);
}

/// Fetches open jobs for a photographer with the given filter.
final openJobsProvider = FutureProvider.autoDispose
    .family<List<OpenJobItem>, OpenJobsFilter>((ref, filter) async {
      final repo = ref.watch(jobRepositoryProvider);
      return repo.openJobs(filter);
    }, retry: openJobsRetry);

/// Watches the photographer's quote on a specific job.
final myQuoteProvider = StreamProvider.autoDispose.family<Quote?, String>((
  ref,
  jobId,
) {
  final repo = ref.watch(jobRepositoryProvider);
  return repo.watchMyQuote(jobId);
});

/// Watches all quotes sent by the signed-in photographer.
final myQuotesProvider = StreamProvider.autoDispose<List<Quote>>((ref) {
  final repo = ref.watch(jobRepositoryProvider);
  return repo.watchMyQuotes();
});

/// Watches the count of unseen job invites for the photographer tab badge.
final unseenInviteCountProvider = StreamProvider.autoDispose<int>((ref) {
  final repo = ref.watch(jobRepositoryProvider);
  return repo.watchUnseenInviteCount();
});

/// Temporary state controller for JobDraft (Task 7)
class JobDraftController extends Notifier<Object?> {
  @override
  Object? build() => null;
  void update(Object? value) => state = value;
}

final jobDraftControllerProvider =
    NotifierProvider.autoDispose<JobDraftController, Object?>(
      JobDraftController.new,
    );
