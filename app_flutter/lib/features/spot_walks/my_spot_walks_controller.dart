// lib/features/spot_walks/my_spot_walks_controller.dart
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';

/// A row of S29.16.
@immutable
sealed class WalkRow {
  const WalkRow();

  /// Tells the rows apart; the same for one walk on every rebuild.
  String get key;
}

/// A walk kept on this phone.
class LocalWalkRow extends WalkRow {
  const LocalWalkRow(this.item);

  final WalkItem item;

  @override
  String get key => 'local-${item.clientId}';

  @override
  bool operator ==(Object other) => other is LocalWalkRow && other.item == item;

  @override
  int get hashCode => item.hashCode;
}

/// A walk the server has.
class SentWalkRow extends WalkRow {
  const SentWalkRow(this.walk);

  final SpotWalk walk;

  @override
  String get key => 'sent-${walk.id}';

  @override
  bool operator ==(Object other) => other is SentWalkRow && other.walk == walk;

  @override
  int get hashCode => walk.hashCode;
}

/// The walks on this phone, newest first, then those of the server in its
/// order. One the server has but the phone has not dropped yet (its answer was
/// lost) shows once, as the server tells it.
List<WalkRow> mergeWalkRows(List<WalkItem> local, List<SpotWalk> remote) {
  final sent = {for (final w in remote) ?w.clientId};
  final waiting = [
    for (final i in local)
      if (!sent.contains(i.clientId)) i,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  return [
    for (final i in waiting) LocalWalkRow(i),
    for (final w in remote) SentWalkRow(w),
  ];
}

/// Whole days left before [item], not sent, is deleted; at least 1.
int walkDaysLeft(WalkItem item, DateTime now) {
  final left = walkCandidateKeep - now.difference(item.createdAt);
  final days = (left.inMinutes / Duration.minutesPerDay).ceil();
  return days < 1 ? 1 : days;
}

/// The sent walks read so far.
@immutable
class MySpotWalksState {
  const MySpotWalksState({
    this.sent = const [],
    this.next,
    this.loading = false,
    this.failed = false,
    this.loadingMore = false,
    this.moreFailed = false,
  });

  /// Newest first.
  final List<SpotWalk> sent;

  /// The cursor of the next page; null after the last one.
  final String? next;

  /// The first page has not come yet.
  final bool loading;

  /// The first page did not load, or could not be read again.
  final bool failed;
  final bool loadingMore;

  /// The next page did not load; it is asked for again only by a tap.
  final bool moreFailed;

  /// Reaching the end of the list should ask for a page.
  bool get wantsMore => next != null && !loadingMore && !moreFailed;
}

/// The sent walks of a uid on S29.16.
final mySpotWalksControllerProvider = NotifierProvider.autoDispose
    .family<MySpotWalksController, MySpotWalksState, String>(
      MySpotWalksController.new,
    );

/// The live first page of the server plus the older pages the user scrolled
/// to. A change of the first page keeps those, so the list does not jump.
class MySpotWalksController extends Notifier<MySpotWalksState> {
  MySpotWalksController(this.uid);

  final String uid;

  SpotWalkPage? _first;

  /// What was read behind [_first].
  List<SpotWalk> _older = const [];
  String? _next;

  /// Deleted here; the live page may take a while to hear of it.
  final _deleted = <String>{};
  bool _loadingMore = false;
  bool _moreFailed = false;

  /// Bumped when a page in flight no longer fits behind the first one.
  int _generation = 0;

  @override
  MySpotWalksState build() {
    final live = ref.watch(mySpotWalksProvider(uid));
    if (live.value case final page? when !identical(page, _first)) {
      _takeFirst(page);
    }
    return _compose(live);
  }

  void _takeFirst(SpotWalkPage page) {
    final before = _first;
    _first = page;
    final last = page.items.lastOrNull;
    if (before == null || _older.isEmpty || page.next == null || last == null) {
      _generation++;
      _older = const [];
      _next = page.next;
      _loadingMore = _moreFailed = false;
      return;
    }
    // A new walk pushes the oldest ones off the first page: they go on top of
    // the older ones instead of getting lost.
    final ids = {for (final w in page.items) w.id};
    _older = [
      for (final w in before.items.followedBy(_older))
        if (!ids.contains(w.id) && !w.createdAt.isAfter(last.createdAt)) w,
    ];
  }

  MySpotWalksState _compose(AsyncValue<SpotWalkPage> live) => MySpotWalksState(
    sent: [
      for (final w in [...?_first?.items, ..._older])
        if (!_deleted.contains(w.id)) w,
    ],
    next: _next,
    loading: _first == null && !live.hasError,
    failed: live.hasError,
    loadingMore: _loadingMore,
    moreFailed: _moreFailed,
  );

  void _emit() => state = _compose(ref.read(mySpotWalksProvider(uid)));

  Future<void> loadMore() async {
    final cursor = _next;
    if (cursor == null || _loadingMore) return;
    final generation = _generation;
    _loadingMore = true;
    _moreFailed = false;
    _emit();
    SpotWalkPage? page;
    try {
      page = await ref
          .read(spotWalksRepositoryProvider)
          .minePage(after: cursor);
    } on Object catch (e) {
      debugPrint('my spot walks: ${e.runtimeType}');
    }
    if (!ref.mounted || generation != _generation) return;
    _loadingMore = false;
    if (page == null) {
      _moreFailed = true;
    } else {
      final known = {
        for (final w in [...?_first?.items, ..._older]) w.id,
      };
      _older = [
        ..._older,
        for (final w in page.items)
          if (!known.contains(w.id)) w,
      ];
      _next = page.next;
    }
    _emit();
  }

  /// Takes a deleted walk off the list.
  void removed(String walkId) {
    _deleted.add(walkId);
    _emit();
  }

  /// Drops the older pages and reads the first one again; the one on screen
  /// stays until it comes. Ends when it came, failed or takes too long.
  Future<void> refresh() async {
    _generation++;
    _loadingMore = _moreFailed = false;
    if (_first case final first?) {
      _older = const [];
      _next = first.next;
    }
    ref.invalidate(mySpotWalksProvider(uid));
    try {
      await ref
          .read(mySpotWalksProvider(uid).future)
          .timeout(const Duration(seconds: 10));
    } on Object {
      // The state says so.
    }
  }
}
