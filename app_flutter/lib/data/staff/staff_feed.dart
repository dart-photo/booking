// lib/data/staff/staff_feed.dart
import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/staff/staff_json.dart';

/// One page of a staff list; [next] is the server's cursor.
@immutable
class StaffPage<T> {
  const StaffPage({required this.items, this.next});

  factory StaffPage.fromJson(Object? json, T Function(Object? json) read) {
    final j = StaffJson(json);
    return StaffPage(items: j.list('items', read), next: j.optStr('next'));
  }

  final List<T> items;
  final String? next;
}

typedef StaffPageLoader<T> = Future<StaffPage<T>> Function(String? after);

/// How far one server list has been read.
@immutable
class _Source<T> {
  const _Source({this.items = const [], this.next, this.read = false});

  final List<T> items;
  final String? next;

  /// The first page has arrived.
  final bool read;

  bool get hasMore => !read || next != null;
}

/// What one tab of a staff queue shows: one server list, or several joined,
/// each with its own cursor. In memory only.
@immutable
class StaffFeed<T> {
  const StaffFeed._(
    this._sources, {
    required this.items,
    this.error,
    this.loadingMore = false,
  });

  final List<_Source<T>> _sources;
  final List<T> items;

  /// A list that could not be read last time: [items] is not complete.
  final Object? error;
  final bool loadingMore;

  bool get hasMore => _sources.any((s) => s.hasMore);
}

/// Reads a [StaffFeed]. A list that fails leaves the others on screen with
/// [StaffFeed.error]; only when all of them fail is it an error state.
abstract class StaffFeedNotifier<T> extends AsyncNotifier<StaffFeed<T>> {
  List<StaffPageLoader<T>> get loaders;
  String idOf(T item);

  /// Null keeps the server's order, for a single list.
  Comparator<T>? get order => null;

  /// Which read is current; a page asked for before a refresh is dropped.
  int _reading = 0;

  @override
  Future<StaffFeed<T>> build() async {
    _reading++;
    final feed = await _advance([for (final _ in loaders) _Source<T>()]);
    if (feed.error case final error? when !feed._sources.any((s) => s.read)) {
      throw error;
    }
    return feed;
  }

  /// "Xem thêm": the next page of every list that has one, and another try
  /// for one that failed.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null ||
        state.isLoading ||
        current.loadingMore ||
        !current.hasMore) {
      return;
    }
    final reading = _reading;
    state = AsyncData(
      StaffFeed._(current._sources, items: current.items, loadingMore: true),
    );
    final feed = await _advance(current._sources);
    if (ref.mounted && reading == _reading) state = AsyncData(feed);
  }

  Future<StaffFeed<T>> _advance(List<_Source<T>> before) async {
    Object? error;
    final pages = loaders;
    final sources = await Future.wait([
      for (final (i, source) in before.indexed)
        () async {
          if (!source.hasMore) return source;
          try {
            final page = await pages[i](source.next);
            return _Source<T>(
              items: [...source.items, ...page.items],
              next: page.next,
              read: true,
            );
          } on Object catch (e) {
            error ??= e;
            return source;
          }
        }(),
    ]);
    final seen = <String>{};
    final items = [
      for (final source in sources)
        for (final item in source.items)
          if (seen.add(idOf(item))) item,
    ];
    if (order case final order?) items.sort(order);
    return StaffFeed._(sources, items: items, error: error);
  }
}
