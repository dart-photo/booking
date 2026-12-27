// lib/app/spot_walk_host.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/queue/walk_sync_engine.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';

/// Keeps the walks on this phone in step with who is signed in: sends theirs,
/// finishes what an earlier run left, and deletes those of anybody else. Runs
/// also while recording is switched off, so walks already sent off still go.
///
/// `ViewpointSyncHost`, above it, reports the app resumes the engine uses.
class SpotWalkHost extends ConsumerStatefulWidget {
  const SpotWalkHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<SpotWalkHost> createState() => _SpotWalkHostState();
}

class _SpotWalkHostState extends ConsumerState<SpotWalkHost> {
  late final WalkCollector _collector;
  late final WalkSyncEngine _engine;
  late final WalkQueueStore _store;
  String? _uid;
  bool _known = false;

  /// Account changes run one after another, so walks are deleted before the
  /// next account's are sent.
  Future<void> _tail = Future.value();

  @override
  void initState() {
    super.initState();
    _collector = ref.read(walkCollectorProvider.notifier);
    _engine = ref.read(walkSyncEngineProvider);
    _store = ref.read(walkStoreProvider);
    ref.listenManual(authStateProvider, (_, next) {
      if (next.isLoading || next.hasError || !next.hasValue) return;
      final uid = next.value?.uid;
      if (_known && uid == _uid) return;
      _switchTo(uid);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _engine.stop();
    super.dispose();
  }

  void _switchTo(String? uid) {
    final before = _uid;
    _uid = uid;
    _known = true;
    _engine.stop();
    // Now, not after the changes before it: this also stops the recording.
    final dropped = before == null ? null : _guarded(() => _drop(before));
    _tail = _tail.then((_) async {
      await dropped;
      await _guarded(_dropOthers);
      if (!mounted || uid == null || _uid != uid) return;
      _engine.start(uid);
      await _guarded(() => _engine.resume(uid));
      // May ask the server, which the next account must not wait for.
      unawaited(_guarded(() => _finishEarlier(uid)));
    });
  }

  Future<void> _drop(String uid) => _collector.drop(uid, everything: true);

  /// Walks an earlier run did not get to delete.
  Future<void> _dropOthers() async {
    final owners = {for (final i in await _store.listAll()) i.ownerUid};
    for (final owner in owners) {
      if (mounted && owner != _uid) await _drop(owner);
    }
  }

  Future<void> _finishEarlier(String uid) async {
    if (!mounted || _uid != uid) return;
    await _collector.recover();
    if (!mounted || _uid != uid) return;
    await _collector.resolvePending();
  }

  /// A disk that refuses must not keep the rest from running; the next start
  /// tries again.
  static Future<void> _guarded(Future<void> Function() body) async {
    try {
      await body();
    } on Object catch (e) {
      debugPrint('spot walks: ${e.runtimeType}');
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
