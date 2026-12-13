// lib/features/spots/checkin_timeline_screen.dart
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/checkins/checkin_providers.dart';
import 'package:photobooking/data/checkins/checkin_repository.dart';
import 'package:photobooking/data/map/map_engine.dart';
import 'package:photobooking/data/map/map_providers.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/spots/checkin_timeline_analytics.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// Rows per page of the list (spec 12-12 §5).
const checkinTimelinePageSize = 20;

/// The map view reads at most [checkinMapCap] newest check-ins, in pages of
/// [checkinMapPageSize].
const checkinMapPageSize = 100;
const checkinMapCap = 200;

enum CheckinTimelineView { list, map }

/// Where spots are: the timeline API carries no coordinates, so the map view
/// asks the spot directory, and the spot itself for one missing there (the
/// owner still sees hidden or archived spots). A spot that cannot be found
/// gets no pin; it stays in the sheet.
typedef CheckinSpotLocator =
    Future<Map<String, MapPoint>> Function(Set<String> spotIds);

final checkinSpotLocatorProvider = Provider<CheckinSpotLocator>(
  (ref) => (ids) async {
    final out = <String, MapPoint>{};
    try {
      for (final s in await ref.read(spotDirectoryProvider.future)) {
        if (ids.contains(s.spotId)) {
          out[s.spotId] = MapPoint(lat: s.lat, lng: s.lng);
        }
      }
    } catch (_) {
      // The single reads below still try.
    }
    final repo = ref.read(spotRepositoryProvider);
    final missing = ids.difference(out.keys.toSet());
    final found = await Future.wait([
      for (final id in missing)
        repo.spot(id).then<MapPoint?>(
          (s) => s == null ? null : MapPoint(lat: s.lat, lng: s.lng),
          onError: (Object _) => null,
        ),
    ]);
    for (final (i, id) in missing.indexed) {
      if (found[i] case final p?) out[id] = p;
    }
    return out;
  },
);

String _two(int n) => n.toString().padLeft(2, '0');

/// `12/12/2026`: the check-in's day in Vietnam time.
String checkinDate(DateTime takenAt) {
  final d = toVn(takenAt);
  return '${_two(d.day)}/${_two(d.month)}/${d.year}';
}

/// One row of the list: a year heading, a month heading with its count, or a
/// check-in. Months come from the server's `month` (Vietnam time).
sealed class CheckinTimelineRow {
  const CheckinTimelineRow();
}

class CheckinYearRow extends CheckinTimelineRow {
  const CheckinYearRow(this.year);
  final String year;
}

class CheckinMonthRow extends CheckinTimelineRow {
  const CheckinMonthRow(this.month, this.count);
  final int month;

  /// Null for a month that later pages may still add to.
  final int? count;
}

class CheckinItemRow extends CheckinTimelineRow {
  const CheckinItemRow(this.entry);
  final CheckinEntry entry;
}

/// The list rows of [items] (newest first): a year heading when the year
/// changes, then each month with the number of check-ins in it. While
/// [hasMore] (another page exists) the oldest month may be partial, so it
/// has no count.
List<CheckinTimelineRow> checkinTimelineRows(
  List<CheckinEntry> items, {
  bool hasMore = false,
}) {
  final rows = <CheckinTimelineRow>[];
  String? year;
  final groups = groupByVnMonth(items, (e) => e.month);
  for (final (i, g) in groups.indexed) {
    final y = g.monthKey.substring(0, 4);
    if (y != year) rows.add(CheckinYearRow(year = y));
    final m = int.tryParse(g.monthKey.substring(5)) ?? 1;
    rows
      ..add(
        CheckinMonthRow(
          m,
          hasMore && i == groups.length - 1 ? null : g.items.length,
        ),
      )
      ..addAll(g.items.map(CheckinItemRow.new));
  }
  return rows;
}

/// A visited spot on the map: [order] counts from 1 by first visit;
/// [visits] oldest first.
@immutable
class CheckinStop {
  const CheckinStop({required this.order, required this.visits});

  final int order;
  final List<CheckinEntry> visits;

  CheckinEntry get latest => visits.last;
  String get spotId => visits.first.spotId;
  String get spotName => latest.spotName;
}

/// The stops of [newestFirst], in order of first visit (old → new): one per
/// spot, however often it was visited.
List<CheckinStop> checkinStops(List<CheckinEntry> newestFirst) {
  final bySpot = <String, List<CheckinEntry>>{};
  for (final e in newestFirst.reversed) {
    bySpot.putIfAbsent(e.spotId, () => []).add(e);
  }
  return [
    for (final (i, visits) in bySpot.values.indexed)
      CheckinStop(order: i + 1, visits: visits),
  ];
}

/// S29.12: my check-in timeline ([uid] null), or another user's when public
/// (spec 12-12 §5). List grouped by year and month, or a map of the visited
/// spots joined in time order. Only the owner has the visibility switch.
class CheckinTimelineScreen extends ConsumerStatefulWidget {
  const CheckinTimelineScreen({super.key, this.uid});

  final String? uid;

  @override
  ConsumerState<CheckinTimelineScreen> createState() =>
      _CheckinTimelineScreenState();
}

class _CheckinTimelineScreenState extends ConsumerState<CheckinTimelineScreen> {
  bool get _own => widget.uid == null;

  var _view = CheckinTimelineView.list;

  List<CheckinEntry>? _items;
  String? _next;
  Object? _error;
  var _notFound = false;
  var _loadingMore = false;

  bool? _public;

  List<CheckinEntry>? _mapItems;
  var _mapCapped = false;
  Map<String, MapPoint> _points = const {};

  /// Derived once per map load, so a rebuild hands the engine the same path
  /// and the camera is not reframed.
  List<CheckinStop> _stops = const [];
  List<CheckinStop> _located = const [];
  List<MapPoint> _path = const [];
  Object? _mapError;
  var _mapFailed = false;

  CheckinRepository get _repo => ref.read(checkinRepositoryProvider);

  Future<TimelinePage> _fetch({String? cursor, required int limit}) => _own
      ? _repo.myCheckins(cursor: cursor, limit: limit)
      : _repo.userCheckins(widget.uid!, cursor: cursor, limit: limit);

  @override
  void initState() {
    super.initState();
    _logView();
    unawaited(_load());
    if (_own) unawaited(_loadVisibility());
  }

  void _logView() => ref.read(checkinTimelineAnalyticsProvider)(
    'checkin_timeline_view',
    {'view': _view.name, 'own': _own},
  );

  Future<void> _load() async {
    setState(() {
      _items = null;
      _error = null;
      _notFound = false;
    });
    try {
      final page = await _fetch(limit: checkinTimelinePageSize);
      if (!mounted) return;
      setState(() {
        _items = page.items;
        _next = page.next;
      });
    } on CheckinError catch (e) {
      if (!mounted) return;
      setState(() => e.code == 'not_found' ? _notFound = true : _error = e);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  Future<void> _more() async {
    final cursor = _next;
    if (cursor == null || _loadingMore || _items == null) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _fetch(
        cursor: cursor,
        limit: checkinTimelinePageSize,
      );
      if (!mounted) return;
      setState(() {
        _items = [..._items!, ...page.items];
        _next = page.next;
        _loadingMore = false;
      });
    } catch (_) {
      // The next scroll near the end tries again.
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _loadVisibility() async {
    try {
      final value = await _repo.timelinePublic();
      if (mounted) setState(() => _public = value);
    } catch (_) {
      // Without the setting the switch stays hidden; the list still works.
    }
  }

  Future<void> _setPublic(bool value) async {
    final before = _public;
    setState(() => _public = value);
    try {
      await _repo.setTimelinePublic(value);
      ref.read(checkinTimelineAnalyticsProvider)('checkin_visibility_set', {
        'public': value,
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _public = before);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(context.l10n.s2912_saveFailed)));
    }
  }

  Future<void> _loadMap() async {
    setState(() {
      _mapItems = null;
      _mapError = null;
    });
    try {
      final first = await _fetch(limit: checkinMapPageSize);
      final items = [...first.items];
      var capped = false;
      if (first.next case final cursor?) {
        final second = await _fetch(cursor: cursor, limit: checkinMapPageSize);
        items.addAll(second.items);
        capped = second.next != null;
      }
      final points = await ref.read(checkinSpotLocatorProvider)({
        for (final e in items) e.spotId,
      });
      if (!mounted) return;
      final kept = items.take(checkinMapCap).toList();
      final stops = checkinStops(kept);
      final located = [
        for (final s in stops)
          if (points[s.spotId] != null) s,
      ];
      setState(() {
        _mapItems = kept;
        _mapCapped = capped;
        _points = points;
        _stops = stops;
        _located = located;
        _path = [for (final s in located) points[s.spotId]!];
      });
    } catch (e) {
      if (mounted) setState(() => _mapError = e);
    }
  }

  void _setView(CheckinTimelineView view) {
    if (view == _view) return;
    setState(() => _view = view);
    _logView();
    if (view == CheckinTimelineView.map && _mapItems == null) {
      unawaited(_loadMap());
    }
  }

  void _openSpot(String spotId) => context.push('/spots/$spotId');

  Widget _segments() {
    final l = context.l10n;
    return SegmentedTabs<CheckinTimelineView>(
      key: const Key('checkin-view'),
      options: [
        SegmentOption(value: CheckinTimelineView.list, label: l.s2912_list),
        SegmentOption(value: CheckinTimelineView.map, label: l.s2912_map),
      ],
      value: _view,
      onChanged: _setView,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final back = context.canPop()
        ? null
        : IconButton(
            tooltip: l.back,
            icon: const AppIcon(AppIcons.back),
            onPressed: () => context.go(
              _own ? AppTab.profile.path : '/u/${widget.uid}',
            ),
          );
    final map = _view == CheckinTimelineView.map && !_notFound;
    return ScreenCode(
      ScreenCodes.checkinTimeline,
      child: AuroraBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: map
              ? null
              : AppBar(
                  backgroundColor: Colors.transparent,
                  leading: back,
                  title: Text(l.s2912_title),
                ),
          body: map ? _mapBody(context) : _listBody(context),
        ),
      ),
    );
  }

  Widget _listBody(BuildContext context) {
    final l = context.l10n;
    if (_notFound) {
      return EmptyState(
        key: const Key('checkin-private'),
        title: l.s2912_private,
        illustration: const _Illustration(icon: AppIcons.lock),
      );
    }
    final items = _items;
    final head = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          AppSpace.s1,
          AppSpace.s4,
          AppSpace.s2,
        ),
        child: _segments(),
      ),
      if (_own && _public != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.s4,
            0,
            AppSpace.s4,
            AppSpace.s2,
          ),
          child: _VisibilityCard(value: _public!, onChanged: _setPublic),
        ),
    ];
    if (items == null) {
      return ListView(
        children: [
          ...head,
          if (_error != null)
            ErrorState(message: l.s2912_error, onRetry: _load)
          else
            const _Skeleton(),
        ],
      );
    }
    if (items.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...head,
          Expanded(
            child: _own
                ? _ownEmpty(context)
                : EmptyState(
                    key: const Key('checkin-empty'),
                    title: l.s2912_emptyOther,
                    illustration: const _Illustration(icon: AppIcons.pinDrop),
                  ),
          ),
        ],
      );
    }
    final rows = checkinTimelineRows(items, hasMore: _next != null);
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 400) {
          unawaited(_more());
        }
        return false;
      },
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: AppSpace.s6),
          itemCount: head.length + rows.length + (_loadingMore ? 1 : 0),
          itemBuilder: (context, i) {
            if (i < head.length) return head[i];
            final r = i - head.length;
            if (r >= rows.length) {
              return const Padding(
                padding: EdgeInsets.all(AppSpace.s4),
                child: Center(child: DotRingLoader()),
              );
            }
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
              child: switch (rows[r]) {
                CheckinYearRow(:final year) => _YearHeading(year: year),
                CheckinMonthRow(:final month, :final count) => _MonthHeading(
                  label: l.earningsMonth(month),
                  count: count == null ? null : l.s2912_monthCount(count),
                ),
                CheckinItemRow(:final entry) => _EntryTile(
                  entry: entry,
                  onOpen: () => _openSpot(entry.spotId),
                  onPhoto: entry.postId == null
                      ? null
                      : () => context.push('/p/${entry.postId}'),
                ),
              },
            );
          },
        ),
      ),
    );
  }

  /// The Action tab posts for a photographer (S10.01) and finds a
  /// photographer for a customer (S11), whose check-ins come from handovers.
  Widget _ownEmpty(BuildContext context) {
    final l = context.l10n;
    final role =
        ref.watch(currentProfileProvider).value?.role ?? UserRole.customer;
    final photographer = role == UserRole.photographer;
    return EmptyState(
      key: const Key('checkin-empty'),
      title: photographer ? l.s2912_empty : l.s2912_emptyCustomer,
      actionLabel: photographer ? l.s2912_emptyCta : l.s2912_findPhotographer,
      onAction: () => context.go(AppTab.action.path),
      illustration: const _Illustration(icon: AppIcons.pinDrop),
    );
  }

  Widget _mapBody(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? AppColorsDark.accent : AppColors.accent;
    final items = _mapItems;
    final stops = _stops;
    final located = _located;
    final engine = ref.watch(mapEngineProvider);
    return Stack(
      children: [
        Positioned.fill(
          child: _mapFailed
              ? ColoredBox(color: dark ? AppColorsDark.surface : AppColors.surface)
              : Semantics(
                  label: l.s2912_mapLabel,
                  child: engine.route(
                    path: _path,
                    lineColor: accent,
                    markers: [
                      for (final s in located)
                        MapMarker(
                          id: s.spotId,
                          lat: _points[s.spotId]!.lat,
                          lng: _points[s.spotId]!.lng,
                          onTap: () => _openSpot(s.spotId),
                          child: _StopPin(stop: s, accent: accent),
                        ),
                    ],
                    onMapError: () {
                      if (mounted) setState(() => _mapFailed = true);
                    },
                  ),
                ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s3),
            child: Row(
              children: [
                _RoundButton(
                  icon: AppIcons.back,
                  label: l.back,
                  onTap: () => context.canPop()
                      ? context.pop()
                      : context.go(
                          _own ? AppTab.profile.path : '/u/${widget.uid}',
                        ),
                ),
                const SizedBox(width: AppSpace.s2),
                Expanded(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _surface(context),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: _border(context)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: _segments(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        DraggableScrollableSheet(
          initialChildSize: .34,
          minChildSize: .16,
          maxChildSize: .85,
          builder: (context, controller) => DecoratedBox(
            decoration: BoxDecoration(
              color: _surface(context),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadius.xl),
              ),
              border: Border.all(color: _border(context)),
            ),
            child: _MapSheet(
              controller: controller,
              items: items,
              stops: stops,
              capped: _mapCapped,
              error: _mapError,
              onRetry: _loadMap,
              onOpen: _openSpot,
              attribution: _mapFailed ? null : l.s2913_attr,
            ),
          ),
        ),
      ],
    );
  }
}

Color _surface(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColorsDark.surface
    : AppColors.surface;

Color _border(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColorsDark.border
    : AppColors.border;

Color _muted(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColorsDark.surfaceMuted
    : AppColors.surfaceMuted;

class _Illustration extends StatelessWidget {
  const _Illustration({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 96,
    height: 96,
    child: Center(
      child: AppIcon(icon, size: 40, color: context.mutedForeground),
    ),
  );
}

/// "Cho người khác xem dòng thời gian" with its caption; one node for screen
/// readers (label, caption and on/off).
class _VisibilityCard extends StatelessWidget {
  const _VisibilityCard({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return GlassCard(
      highlight: false,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s3),
        child: MergeSemantics(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.s2912_visibility,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      value ? l.s2912_visibilityOn : l.s2912_visibilityOff,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpace.s2),
              Switch(
                key: const Key('checkin-visibility'),
                value: value,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _YearHeading extends StatelessWidget {
  const _YearHeading({required this.year});

  final String year;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpace.s3, bottom: AppSpace.s1),
    child: Semantics(
      header: true,
      child: Text(
        year,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
  );
}

class _MonthHeading extends StatelessWidget {
  const _MonthHeading({required this.label, required this.count});

  final String label;
  final String? count;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w600,
      color: context.mutedForeground,
    );
    return Container(
      padding: const EdgeInsets.only(top: AppSpace.s2, bottom: AppSpace.s1),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: _border(context))),
      ),
      child: Semantics(
        header: true,
        child: Row(
          children: [
            Expanded(child: Text(label, style: style)),
            if (count case final count?) Text(count, style: style),
          ],
        ),
      ),
    );
  }
}

/// "Đúng mùa" in words with its leaf, never colour alone.
class _InSeasonTag extends StatelessWidget {
  const _InSeasonTag();

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? AppColorsDark.accent : AppColors.accent;
    return Container(
      margin: const EdgeInsets.only(top: 3),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2, vertical: 2),
      decoration: BoxDecoration(
        color: dark ? AppColorsDark.accentSoft : AppColors.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppIcon(AppIcons.eco, size: 12, color: accent),
          const SizedBox(width: 3),
          Flexible(
            child: Text(
              context.l10n.s2912_inSeason,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: accent,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One check-in: the post's photo (or a camera for a handover), the spot,
/// "{date} · {city}" and "Đúng mùa". The row opens S29.02, the photo S02.02.
class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.onOpen,
    required this.onPhoto,
  });

  final CheckinEntry entry;
  final VoidCallback onOpen;
  final VoidCallback? onPhoto;

  static const _size = 54.0;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final url = entry.imageUrl;
    final Widget thumb;
    if (entry.postId != null && url != null && url.isNotEmpty) {
      thumb = GestureDetector(
        key: Key('checkin-photo-${entry.id}'),
        onTap: onPhoto,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: SizedBox.square(
            dimension: _size,
            child: NetworkPhoto(url: url),
          ),
        ),
      );
    } else {
      thumb = Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: _muted(context),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Center(
          child: AppIcon(
            entry.postId == null ? AppIcons.camera : AppIcons.image,
            color: context.mutedForeground,
          ),
        ),
      );
    }
    return Material(
      key: Key('checkin-row-${entry.id}'),
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              thumb,
              const SizedBox(width: AppSpace.s2h),
              Expanded(
                child: Semantics(
                  link: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.spotName,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        l.s2912_dateCity(checkinDate(entry.takenAt), entry.city),
                        style: theme.textTheme.bodySmall,
                      ),
                      if (entry.source == CheckinSource.handover)
                        Text(
                          l.s2912_handover,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: context.mutedForeground,
                          ),
                        ),
                      if (entry.inSeason) const _InSeasonTag(),
                    ],
                  ),
                ),
              ),
              AppIcon(AppIcons.chevron, color: context.mutedForeground),
            ],
          ),
        ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton();

  @override
  Widget build(BuildContext context) {
    return AppSkeleton.group(
      child: Padding(
        key: const Key('checkin-skeleton'),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        child: Column(
          children: [
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    AppSkeleton.box(width: 54, height: 54, radius: AppRadius.lg),
                    const SizedBox(width: AppSpace.s2h),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppSkeleton.line(widthFactor: .6),
                          const SizedBox(height: AppSpace.s2),
                          AppSkeleton.line(widthFactor: .4),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: _surface(context),
        shape: CircleBorder(side: BorderSide(color: _border(context))),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s2h),
            child: AppIcon(icon, size: 20),
          ),
        ),
      ),
    );
  }
}

/// A numbered stop (order of first visit); a revisited spot carries "×n".
class _StopPin extends StatelessWidget {
  const _StopPin({required this.stop, required this.accent});

  final CheckinStop stop;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final n = stop.visits.length;
    return Semantics(
      button: true,
      label: l.s2912_pinLabel(stop.order, stop.spotName, n),
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accent,
              border: Border.all(color: Colors.white, width: 2.5),
              boxShadow: const [
                BoxShadow(color: Color(0x59000000), blurRadius: 4),
              ],
            ),
            child: FittedBox(
              child: Text(
                '${stop.order}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: dark
                      ? AppColorsDark.accentForeground
                      : AppColors.accentForeground,
                ),
              ),
            ),
          ),
          if (n > 1)
            Positioned(
              right: -4,
              bottom: -2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: _surface(context),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: _border(context)),
                ),
                child: Text(
                  l.s2912_pinCount(n),
                  textScaler: TextScaler.noScaling,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The collapsed sheet of the map view: "{n} lần chụp · {m} điểm", the years,
/// the cap note, then the stops in time order.
class _MapSheet extends StatelessWidget {
  const _MapSheet({
    required this.controller,
    required this.items,
    required this.stops,
    required this.capped,
    required this.error,
    required this.onRetry,
    required this.onOpen,
    required this.attribution,
  });

  final ScrollController controller;
  final List<CheckinEntry>? items;
  final List<CheckinStop> stops;
  final bool capped;
  final Object? error;
  final VoidCallback onRetry;
  final ValueChanged<String> onOpen;
  final String? attribution;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? AppColorsDark.accent : AppColors.accent;
    final items = this.items;
    final years = items == null || items.isEmpty
        ? null
        : (
            first: items.last.month.substring(0, 4),
            last: items.first.month.substring(0, 4),
          );
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        AppSpace.s2,
        AppSpace.s4,
        AppSpace.s4,
      ),
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: _border(context),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: AppSpace.s2),
        if (error != null)
          ErrorState(message: l.s2912_error, onRetry: onRetry)
        else if (items == null)
          const Padding(
            padding: EdgeInsets.all(AppSpace.s4),
            child: Center(child: DotRingLoader()),
          )
        else ...[
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpace.s2,
            children: [
              Text(
                l.s2912_mapSummary(items.length, stops.length),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (years != null)
                Text(
                  years.first == years.last
                      ? years.first
                      : '${years.first}–${years.last}',
                  style: theme.textTheme.bodySmall,
                ),
            ],
          ),
          if (capped)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s1),
              child: Text(
                l.s2912_mapCap(checkinMapCap),
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (attribution != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpace.s1),
              child: Text(
                attribution!,
                style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
              ),
            ),
          const SizedBox(height: AppSpace.s1),
          for (final s in stops)
            Material(
              key: Key('checkin-stop-${s.spotId}'),
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onOpen(s.spotId),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 24,
                        child: Text(
                          '${s.order}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.spotName,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              _stopLine(l, s),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      AppIcon(AppIcons.chevron, color: context.mutedForeground),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  /// "2 lần · gần nhất 12/12/2026 · Đúng mùa", "18/10/2026",
  /// "03/12/2026 · Buổi chụp có thợ": about the latest visit.
  static String _stopLine(AppLocalizations l, CheckinStop s) {
    final latest = s.latest;
    final date = checkinDate(latest.takenAt);
    return [
      s.visits.length > 1 ? l.s2912_visits(s.visits.length, date) : date,
      if (latest.source == CheckinSource.handover) l.s2912_handover,
      if (latest.inSeason) l.s2912_inSeason,
    ].join(' · ');
  }
}
