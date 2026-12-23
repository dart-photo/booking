import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/ads/ads_policy.dart';
import 'package:photobooking/data/ads/ads_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/recommendation/recommendation_models.dart';
import 'package:photobooking/data/recommendation/recommendation_providers.dart';
import 'package:photobooking/data/safety/safety_providers.dart';
import 'package:photobooking/features/discovery/auth_reset.dart';
import 'package:photobooking/features/explore/location_controller.dart';

@immutable
class FindFilters {
  const FindFilters({
    this.specialtyId,
    this.styleId,
    this.date,
    this.budgetMax,
    this.minTomatoPct,
    this.sort = RecommendationSort.best,
  });

  final String? specialtyId;
  final String? styleId;

  /// A calendar date (Vietnam) at local midnight; only year, month and day
  /// matter.
  final DateTime? date;
  final int? budgetMax;

  /// Least share of tomatoes (80, 90, 95); a provider with fewer than
  /// [kTomatoPctMinReviews] reviews never passes it.
  final int? minTomatoPct;
  final RecommendationSort sort;

  bool get hasAny =>
      specialtyId != null ||
      styleId != null ||
      date != null ||
      budgetMax != null ||
      minTomatoPct != null;

  @override
  bool operator ==(Object other) =>
      other is FindFilters &&
      other.specialtyId == specialtyId &&
      other.styleId == styleId &&
      other.date == date &&
      other.budgetMax == budgetMax &&
      other.minTomatoPct == minTomatoPct &&
      other.sort == sort;

  @override
  int get hashCode =>
      Object.hash(specialtyId, styleId, date, budgetMax, minTomatoPct, sort);
}

class FindFiltersController extends Notifier<FindFilters> {
  static const _keep = Object();

  @override
  FindFilters build() {
    resetOnUserChange(ref, ref.invalidateSelf);
    return const FindFilters();
  }

  FindFilters _with({
    Object? specialtyId = _keep,
    Object? styleId = _keep,
    Object? date = _keep,
    Object? budgetMax = _keep,
    Object? minTomatoPct = _keep,
    RecommendationSort? sort,
  }) => FindFilters(
    specialtyId: identical(specialtyId, _keep)
        ? state.specialtyId
        : specialtyId as String?,
    styleId: identical(styleId, _keep) ? state.styleId : styleId as String?,
    date: identical(date, _keep) ? state.date : date as DateTime?,
    budgetMax: identical(budgetMax, _keep)
        ? state.budgetMax
        : budgetMax as int?,
    minTomatoPct: identical(minTomatoPct, _keep)
        ? state.minTomatoPct
        : minTomatoPct as int?,
    sort: sort ?? state.sort,
  );

  void setSpecialty(String? v) => state = _with(specialtyId: v);
  void setStyle(String? v) => state = _with(styleId: v);

  /// Always stored as a local `DateTime(y, m, d)`, so the same day from a
  /// UTC or a local source is one value.
  void setDate(DateTime? v) =>
      state = _with(date: v == null ? null : DateTime(v.year, v.month, v.day));
  void setBudget(int? v) => state = _with(budgetMax: v);
  void setMinTomatoPct(int? v) => state = _with(minTomatoPct: v);
  void setSort(RecommendationSort v) => state = _with(sort: v);

  /// Removes every filter and keeps the chosen sort.
  void clear() => state = FindFilters(sort: state.sort);
}

/// Kept while the app runs, so the choices survive switching tabs.
final findFiltersProvider =
    NotifierProvider<FindFiltersController, FindFilters>(
      FindFiltersController.new,
    );

@immutable
class FindResults {
  const FindResults({
    this.items = const [],
    this.cursor,
    this.usedFallback = false,
    this.loadingMore = false,
    this.requestId = '',
    this.algorithmVersion = '',
    this.unlocks = 0,
  });

  final List<RecommendedPhotographer> items;
  final String? cursor;
  final bool usedFallback;
  final bool loadingMore;
  final String requestId;
  final String algorithmVersion;

  /// Ads watched to see more photographers (#431); a new query (filters,
  /// sort, area or a refresh) starts again at 0.
  final int unlocks;

  FindResults copyWith({bool? loadingMore, int? unlocks}) => FindResults(
    items: items,
    cursor: cursor,
    usedFallback: usedFallback,
    loadingMore: loadingMore ?? this.loadingMore,
    requestId: requestId,
    algorithmVersion: algorithmVersion,
    unlocks: unlocks ?? this.unlocks,
  );
}

/// How many of [r]'s photographers S02.06 shows (#431): all of them with the
/// unlock gate off, else the free ones plus one batch per ad watched. The gate
/// is UX only: the pool is on the device, nothing is enforced server-side.
int visibleCount(FindResults r, AdsPolicy p) => p.unlockOn
    ? math.min(
        r.items.length,
        p.unlock.freeCount + r.unlocks * p.unlock.batchSize,
      )
    : r.items.length;

/// Whether [r] still has photographers behind the unlock gate: more loaded
/// than shown, or more pages to load once the window reaches them.
bool hasLocked(FindResults r, AdsPolicy p) =>
    p.unlockOn && (r.items.length > visibleCount(r, p) || r.cursor != null);

class FindResultsController extends AsyncNotifier<FindResults> {
  static const pageSize = 20;

  /// A rating filter that empties a whole page looks at the next pages, up to
  /// this many in a row.
  static const maxEmptyPages = 4;

  /// Bumped by every rebuild (filters or area changed) so a page that was in
  /// flight for the old query is dropped.
  int _generation = 0;

  @override
  Future<FindResults> build() async {
    final filters = ref.watch(findFiltersProvider);
    final geohash6 = ref.watch(
      exploreResolutionProvider.select((r) => r.origin?.geohash6),
    );
    _generation++;
    return _fetch(
      filters,
      geohash6,
      cursor: null,
      previous: const FindResults(),
    );
  }

  Future<FindResults> _fetch(
    FindFilters f,
    String? geohash6, {
    required String? cursor,
    required FindResults previous,
  }) async {
    final recommender = ref.read(recommendationRepositoryProvider);
    final collected = <RecommendedPhotographer>[];
    var page = await recommender.recommendPhotographers(
      _query(f, geohash6, cursor),
    );
    var usedFallback = previous.usedFallback || page.usedFallback;
    collected.addAll(_visible(page.items, f));
    for (
      var i = 1;
      i < maxEmptyPages && collected.isEmpty && page.nextCursor != null;
      i++
    ) {
      page = await recommender.recommendPhotographers(
        _query(f, geohash6, page.nextCursor),
      );
      usedFallback = usedFallback || page.usedFallback;
      collected.addAll(_visible(page.items, f));
    }
    return FindResults(
      items: [...previous.items, ...collected],
      cursor: page.nextCursor,
      usedFallback: usedFallback,
      requestId: page.requestId,
      algorithmVersion: page.algorithmVersion,
      unlocks: previous.unlocks,
    );
  }

  RecommendationQuery _query(FindFilters f, String? geohash6, String? cursor) =>
      RecommendationQuery(
        specialtyId: f.specialtyId,
        styleId: f.styleId,
        date: f.date,
        geohash6: geohash6,
        budgetMax: f.budgetMax,
        sort: f.sort,
        limit: pageSize,
        cursor: cursor,
      );

  /// Drops providers who cannot be booked yet or are hidden, then applies the tomato floor.
  List<RecommendedPhotographer> _visible(
    List<RecommendedPhotographer> items,
    FindFilters f,
  ) {
    final hiddenUsers = ref.read(hiddenUsersProvider);
    return items
        .where(
          (i) =>
              !hiddenUsers.contains(i.photographer.id) &&
              i.photographer.acceptingOrders &&
              !i.photographer.hiddenFromDiscovery &&
              !i.photographer.deletionPending &&
              (f.minTomatoPct == null ||
                  (i.photographer.hasTomatoPct &&
                      i.photographer.tomatoPct >= f.minTomatoPct!)),
        )
        .toList();
  }

  Future<void> loadMore() async {
    final current = state.value;
    // A reload keeps the previous value while it runs; paging from it would
    // write the old list over the fresh results.
    if (state.isLoading ||
        current == null ||
        current.cursor == null ||
        current.loadingMore) {
      return;
    }
    final mine = _generation;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final next = await _fetch(
        ref.read(findFiltersProvider),
        ref.read(exploreResolutionProvider).origin?.geohash6,
        cursor: current.cursor,
        previous: current,
      );
      // The filters or the area changed while the page was in flight: drop it.
      if (!ref.mounted) {
        return;
      }
      // An unlock while the page was in flight is kept. Read before the
      // generation check: reading `state` runs a pending rebuild (filters
      // changed meanwhile), which bumps the generation and drops this page.
      final unlocks = _unlocks(next);
      if (mine == _generation) {
        state = AsyncData(next.copyWith(unlocks: unlocks));
      }
    } catch (_) {
      if (!ref.mounted) {
        return;
      }
      final unlocks = _unlocks(current);
      if (mine == _generation) {
        state = AsyncData(
          current.copyWith(loadingMore: false, unlocks: unlocks),
        );
      }
    }
  }

  int _unlocks(FindResults fallback) =>
      state.value?.unlocks ?? fallback.unlocks;

  /// One more batch after an ad (#431). When the wider window reaches past
  /// what is loaded, the next page loads (still [pageSize] at a time).
  void unlockNext() {
    final current = state.value;
    if (current == null) {
      return;
    }
    final next = current.copyWith(unlocks: current.unlocks + 1);
    state = AsyncData(next);
    final policy = ref.read(adsPolicyProvider);
    final window =
        policy.unlock.freeCount + next.unlocks * policy.unlock.batchSize;
    if (policy.unlockOn && window > next.items.length && next.cursor != null) {
      unawaited(loadMore());
    }
  }

  /// "Click": the user opened this photographer from the list. Best effort.
  void sendClick(RecommendedPhotographer item) {
    final current = state.value;
    if (current == null) {
      return;
    }
    unawaited(
      ref.read(recommendationRepositoryProvider).sendFeedback([
        RecommendationSignal(
          type: SignalType.click,
          requestId: current.requestId,
          photographerId: item.photographer.id,
          rank: item.rank,
          algorithmVersion: current.algorithmVersion,
          at: ref.read(clockProvider)(),
        ),
      ]),
    );
  }
}

final findResultsProvider =
    AsyncNotifierProvider<FindResultsController, FindResults>(
      FindResultsController.new,
    );
