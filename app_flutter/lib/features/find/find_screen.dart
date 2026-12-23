import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/ads/ads_policy.dart';
import 'package:photobooking/data/ads/ads_providers.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/recommendation/recommendation_models.dart';
import 'package:photobooking/data/taxonomy/builtin_taxonomy.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/ads/unlock_more.dart';
import 'package:photobooking/features/discovery/book_entry.dart';
import 'package:photobooking/features/discovery/photographer_meta.dart';
import 'package:photobooking/features/explore/area_picker_sheet.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/find/find_controller.dart';
import 'package:photobooking/features/find/find_sheets.dart';
import 'package:photobooking/features/instant/instant_find_button.dart';
import 'package:photobooking/features/jobs/job_entry.dart';

/// Items load when fewer than this many dp remain below the viewport.
const _loadMoreExtent = 600.0;

const _noteIconSize = 14.0;

/// S02.06: compare photographers by area, day, service, price and % cà chua.
class FindPhotographerScreen extends ConsumerStatefulWidget {
  const FindPhotographerScreen({
    super.key,
    this.initialSpecialty,
    this.initialStyle,
    this.initialArea,
  });

  final String? initialSpecialty;
  final String? initialStyle;
  final String? initialArea;

  @override
  ConsumerState<FindPhotographerScreen> createState() =>
      _FindPhotographerScreenState();
}

class _FindPhotographerScreenState
    extends ConsumerState<FindPhotographerScreen> {
  final _scroll = ScrollController();
  String? _applied;

  /// The cursor the viewport fill already asked for, so a failing page is not
  /// retried in a loop.
  String? _filledFor;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          !_gated() &&
          _scroll.position.extentAfter < _loadMoreExtent) {
        ref.read(findResultsProvider.notifier).loadMore();
      }
    });
    _applyInitial();
  }

  @override
  void didUpdateWidget(FindPhotographerScreen old) {
    super.didUpdateWidget(old);
    _applyInitial();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Applies the filters that came with the link, once per distinct link.
  void _applyInitial() {
    final key =
        '${widget.initialSpecialty}|${widget.initialStyle}|${widget.initialArea}';
    if (key == '$_applied' || key == 'null|null|null') {
      _applied = key;
      return;
    }
    _applied = key;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) {
        return;
      }
      final filters = ref.read(findFiltersProvider.notifier);
      if (widget.initialSpecialty != null) {
        filters.setSpecialty(widget.initialSpecialty);
      }
      if (widget.initialStyle != null) {
        filters.setStyle(widget.initialStyle);
      }
      final areaId = widget.initialArea;
      if (areaId != null) {
        final areas = await ref.read(areasProvider.future);
        final match = areas.where((a) => a.id == areaId);
        if (match.isNotEmpty && mounted) {
          await ref
              .read(locationControllerProvider.notifier)
              .chooseArea(match.first);
        }
      }
    });
  }

  /// Loaded photographers are still hidden behind the unlock gate (#431):
  /// scrolling to the end must not page in more nobody can see yet.
  bool _gated() {
    final data = ref.read(findResultsProvider).value;
    return data != null &&
        visibleCount(data, ref.read(adsPolicyProvider)) < data.items.length;
  }

  /// A page the % cà chua filter shrank can leave the list shorter than the
  /// viewport: nothing scrolls, so ask for the next page once per cursor
  /// until the list fills or the pages run out.
  void _fillViewport() {
    if (!mounted || !_scroll.hasClients) {
      return;
    }
    final results = ref.read(findResultsProvider);
    if (results.isLoading) {
      return;
    }
    final data = results.value;
    final cursor = data?.cursor;
    if (data == null ||
        cursor == null ||
        data.loadingMore ||
        cursor == _filledFor ||
        _gated() ||
        _scroll.position.extentAfter >= _loadMoreExtent) {
      return;
    }
    _filledFor = cursor;
    ref.read(findResultsProvider.notifier).loadMore();
  }

  DateTime _today() {
    final vn = toVn(ref.read(clockProvider)());
    return DateTime(vn.year, vn.month, vn.day);
  }

  Future<void> _pickDate(FindFilters filters) async {
    final r = await pickDate(context, current: filters.date, today: _today());
    if (r != null) {
      ref.read(findFiltersProvider.notifier).setDate(r.value);
    }
  }

  Widget _chipRow(List<Widget> chips) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
    child: Row(
      children: [
        for (var i = 0; i < chips.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpace.s2),
          chips[i],
        ],
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final filters = ref.watch(findFiltersProvider);
    final filterCtl = ref.read(findFiltersProvider.notifier);
    final results = ref.watch(findResultsProvider);
    final origin = ref.watch(exploreResolutionProvider.select((r) => r.origin));
    WidgetsBinding.instance.addPostFrameCallback((_) => _fillViewport());

    final chipRows = [
      SliverToBoxAdapter(
        child: _chipRow([
          AppChip(
            key: const Key('find-area-chip'),
            label: origin == null
                ? l.locationChooseArea
                : (origin.areaName ?? l.findNearMe),
            selected: origin != null,
            onChanged: (_) => showAreaPicker(context),
          ),
          AppChip(
            key: const Key('find-date'),
            label: filters.date == null ? l.findDate : formatDay(filters.date!),
            selected: filters.date != null,
            onChanged: (_) => _pickDate(filters),
          ),
          AppChip(
            key: const Key('find-service'),
            label: filters.specialtyId == null
                ? l.findService
                : specialtyLabel(filters.specialtyId!),
            selected: filters.specialtyId != null,
            onChanged: (_) async {
              final r = await pickSpecialty(
                context,
                current: filters.specialtyId,
              );
              if (r != null) {
                filterCtl.setSpecialty(r.value);
              }
            },
          ),
          if (filters.styleId != null)
            AppChip(
              key: const Key('find-style'),
              label: styleLabel(filters.styleId!),
              selected: true,
              onChanged: (_) => filterCtl.setStyle(null),
            ),
          AppChip(
            key: const Key('find-price'),
            label: filters.budgetMax == null
                ? l.findPrice
                : l.findPriceUnder(
                    formatMoney(filters.budgetMax!, short: true),
                  ),
            selected: filters.budgetMax != null,
            onChanged: (_) async {
              final r = await pickBudget(context, current: filters.budgetMax);
              if (r != null) {
                filterCtl.setBudget(r.value);
              }
            },
          ),
          AppChip(
            key: const Key('find-rating'),
            label: filters.minTomatoPct == null
                ? l.findRating
                : l.findTomatoMin(filters.minTomatoPct!),
            semanticsLabel: filters.minTomatoPct == null
                ? null
                : l.findTomatoChipA11y(filters.minTomatoPct!),
            selected: filters.minTomatoPct != null,
            // Mock S02.06: "🍅 90%+", the icon in the chip's own text colour.
            leading: filters.minTomatoPct == null
                ? null
                : Builder(
                    builder: (context) => VerdictIcon(
                      VerdictKind.tomato,
                      size: 16,
                      color: IconTheme.of(context).color,
                    ),
                  ),
            onChanged: (_) async {
              final r = await pickMinTomatoPct(
                context,
                current: filters.minTomatoPct,
              );
              if (r != null) {
                filterCtl.setMinTomatoPct(r.value);
              }
            },
          ),
        ]),
      ),
      SliverToBoxAdapter(
        child: _chipRow([
          for (final (key, sort, label) in [
            ('find-sort-best', RecommendationSort.best, l.findSortBest),
            ('find-sort-near', RecommendationSort.near, l.findSortNear),
            ('find-sort-price', RecommendationSort.price, l.findSortPrice),
            ('find-sort-rating', RecommendationSort.rating, l.findSortRating),
          ])
            AppChip(
              key: Key(key),
              kind: AppChipKind.context,
              label: label,
              selected: filters.sort == sort,
              onChanged: (_) => filterCtl.setSort(sort),
            ),
        ]),
      ),
    ];

    return ScreenCode(
      ScreenCodes.findPhotographer,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          centerTitle: false,
          titleTextStyle: tabRootTitleStyle(context),
          title: Text(l.tabFind),
          actions: [
            IconButton(
              key: const Key('find-area'),
              tooltip: l.locationChooseArea,
              icon: const AppIcon(AppIcons.place),
              onPressed: () => showAreaPicker(context),
            ),
          ],
        ),
        body: CustomScrollView(
          controller: _scroll,
          slivers: [
            ...chipRows,
            // Mock `#S02.06-instant`: above the result count, customers only.
            const SliverToBoxAdapter(child: InstantFindButton()),
            SliverToBoxAdapter(
              child: AsyncView<FindResults>(
                value: results,
                onRetry: () => ref.invalidate(findResultsProvider),
                skeleton: (_) => Padding(
                  padding: const EdgeInsets.all(AppSpace.s4),
                  child: Column(
                    children: [
                      PhotographerCard.skeleton(),
                      const SizedBox(height: AppSpace.s3),
                      PhotographerCard.skeleton(),
                    ],
                  ),
                ),
                isEmpty: (data) => data.items.isEmpty,
                empty: (_) {
                  final isCustomer =
                      ref.watch(currentProfileProvider).value?.role ==
                      UserRole.customer;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        EmptyState(
                          title: l.findNoResult,
                          body: l.findNoResultBody,
                          actionLabel: filters.hasAny ? l.findClear : null,
                          onAction: filters.hasAny
                              ? ref.read(findFiltersProvider.notifier).clear
                              : null,
                        ),
                        if (isCustomer) ...[
                          const SizedBox(height: AppSpace.s4),
                          AppButton.outline(
                            l.findPostJob,
                            onPressed: () => startJobPost(context, ref),
                          ),
                        ],
                      ],
                    ),
                  );
                },
                error: (context, err, stack) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.s8),
                  child: Center(
                    child: ErrorState(
                      message: l.findLoadError,
                      onRetry: () => ref.invalidate(findResultsProvider),
                    ),
                  ),
                ),
                data: (context, data) =>
                    _ResultsHeader(data: data, filters: filters),
              ),
            ),
            // The cards are a lazy sliver: only the rows on screen are built.
            // Like AsyncView, a reload keeps the previous cards on screen.
            if (results.value case final data? when data.items.isNotEmpty)
              _ResultsList(
                data: data,
                filters: filters,
                policy: ref.watch(adsPolicyProvider),
                // The tile showed the ad (showUnlockAd) before calling back.
                onUnlock: () =>
                    ref.read(findResultsProvider.notifier).unlockNext(),
                onProfile: (item) {
                  ref.read(findResultsProvider.notifier).sendClick(item);
                  context.push('/u/${item.photographer.id}');
                },
                onBook: (item) => startBooking(
                  context,
                  ref,
                  photographerId: item.photographer.id,
                  date: filters.date,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Count line and fallback note above the cards.
class _ResultsHeader extends StatelessWidget {
  const _ResultsHeader({required this.data, required this.filters});

  final FindResults data;
  final FindFilters filters;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final count = '${data.items.length}${data.cursor != null ? '+' : ''}';
    final countText = filters.date == null
        ? l.findCount(count)
        : l.findCountOnDay(count, formatDay(filters.date!));

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s2,
        AppSpace.s4,
        AppSpace.s2,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(countText, style: theme.textTheme.bodySmall),
          if (data.usedFallback)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s1),
              child: Row(
                children: [
                  const AppIcon(AppIcons.info, size: _noteIconSize),
                  const SizedBox(width: AppSpace.s1),
                  Expanded(
                    child: Text(
                      l.findFallbackNote,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// The photographer cards as a lazy sliver (one or two per row), then the
/// unlock tile while some are behind the ad gate (#431), the paging loader
/// and the bottom space.
class _ResultsList extends StatelessWidget {
  const _ResultsList({
    required this.data,
    required this.filters,
    required this.policy,
    required this.onUnlock,
    required this.onProfile,
    required this.onBook,
  });

  final FindResults data;
  final FindFilters filters;
  final AdsPolicy policy;
  final VoidCallback onUnlock;
  final void Function(RecommendedPhotographer item) onProfile;
  final void Function(RecommendedPhotographer item) onBook;

  @override
  Widget build(BuildContext context) {
    return SliverMainAxisGroup(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
          sliver: SliverLayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.crossAxisExtent >= 600.0 ? 2 : 1;
              final itemCount = visibleCount(data, policy);
              final rows = (itemCount / columns).ceil();
              final day = filters.date;
              return SliverList.separated(
                itemCount: rows,
                separatorBuilder: (_, _) => const SizedBox(height: AppSpace.s3),
                itemBuilder: (context, row) {
                  if (columns == 1) {
                    return _buildCard(context, data.items[row], day);
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var k = 0; k < columns; k++) ...[
                        if (k > 0) const SizedBox(width: AppSpace.s3),
                        Expanded(
                          child: row * columns + k < itemCount
                              ? _buildCard(
                                  context,
                                  data.items[row * columns + k],
                                  day,
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  );
                },
              );
            },
          ),
        ),
        // One tile across the row (both columns on a wide screen).
        if (hasLocked(data, policy))
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              AppSpace.s3,
              AppSpace.s4,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: UnlockMoreTile(
                batchSize: policy.unlock.batchSize,
                onUnlocked: onUnlock,
              ),
            ),
          ),
        if (data.loadingMore)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.all(AppSpace.s4),
              child: Center(child: SignatureLoader(size: LoaderSize.inline)),
            ),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: AppSpace.s8)),
      ],
    );
  }

  Widget _buildCard(
    BuildContext context,
    RecommendedPhotographer item,
    DateTime? day,
  ) {
    final l = context.l10n;
    final p = item.photographer;
    return PhotographerCard(
      key: Key('find-card-${p.id}'),
      data: p,
      reasons: item.reasons,
      distanceKm: item.distanceKm,
      availabilityLabel: day != null
          ? l.reasonFreeOnDate(formatDayMonth(day))
          : freeThisWeekLabel(p, vnToday(DateTime.now().toUtc()), l),
      bookLabel: day == null ? null : l.findBookDay(weekdayLabel(day.weekday)),
      onProfile: () => onProfile(item),
      onBook: () => onBook(item),
    );
  }
}
