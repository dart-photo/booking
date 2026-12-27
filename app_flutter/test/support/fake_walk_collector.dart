// test/support/fake_walk_collector.dart
//
// What the maps hand to the walk collector, without a disk.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';

/// The switch of S22.03-map (with the user and the flag), for [FakeWalks].
class WalkSwitch extends Notifier<bool> {
  WalkSwitch(this._on);
  final bool _on;

  @override
  bool build() => _on;

  void set(bool on) => state = on;
}

class FakeWalkFeed implements WalkFeed {
  FakeWalkFeed(this.session, this.source, this.target, this._changed);

  final String session;
  final WalkSource source;
  final Spot? target;
  final void Function() _changed;
  final fixes = <LocationFix>[];
  int pauses = 0;
  bool closed = false;

  @override
  void add(LocationFix fix) => fixes.add(fix);

  @override
  void pause() => pauses++;

  @override
  Future<void> close() async {
    closed = true;
    _changed();
  }
}

/// Records the feeds opened while collecting is allowed.
class FakeWalkCollector extends WalkCollector {
  final feeds = <FakeWalkFeed>[];

  FakeWalkFeed get feed => feeds.last;
  Iterable<FakeWalkFeed> get openFeeds => feeds.where((f) => !f.closed);

  @override
  bool build() {
    ref.listen(walkCollectAllowedProvider, (_, _) => _publish());
    return false;
  }

  @override
  WalkFeed open(String session, WalkSource source, {Spot? target}) {
    final feed = FakeWalkFeed(session, source, target, _publish);
    if (ref.read(walkCollectAllowedProvider)) feeds.add(feed);
    _publish();
    return feed;
  }

  void _publish() => scheduleMicrotask(() {
    if (!ref.mounted) return;
    state = openFeeds.isNotEmpty && ref.read(walkCollectAllowedProvider);
  });
}

/// A collector for a test world: put [overrides] in its container.
class FakeWalks {
  FakeWalks({bool allowed = true})
    : allowed = NotifierProvider<WalkSwitch, bool>(() => WalkSwitch(allowed));

  final NotifierProvider<WalkSwitch, bool> allowed;
  final collector = FakeWalkCollector();

  List<Override> get overrides => [
    walkCollectAllowedProvider.overrideWith((ref) => ref.watch(allowed)),
    collectorOverride,
  ];

  /// Alone, for a test with the real consent.
  Override get collectorOverride =>
      walkCollectorProvider.overrideWith(() => collector);
}
