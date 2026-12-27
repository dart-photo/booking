// lib/app/spot_walk_host.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/app/router.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/queue/walk_sync_engine.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_gate.dart';
import 'package:photobooking/features/spot_walks/walk_prompt_sheet.dart';

/// Whether the invitation of S29.07 may open over the page at [location]: not
/// over signing in, paying, ordering or a live request, nor over a map.
@visibleForTesting
bool walkPromptFits(String location) {
  const busy = {
    'login',
    'register',
    'splash',
    'session-error',
    'onboarding',
    'account',
    'setup',
    'verify',
    'instant',
    'work',
  };
  final parts = Uri.parse(location).pathSegments;
  if (parts.isEmpty) return true;
  if (busy.contains(parts.first)) return false;
  if (parts.any({'pay', 'book', 'tickets', 'join'}.contains)) return false;
  return !(parts.first == 'spots' &&
      parts.length > 2 &&
      (parts[1] == 'walk' || parts[2] == 'map'));
}

/// Keeps the walks on this phone in step with who is signed in: sends theirs,
/// finishes what an earlier run left, and deletes those of anybody else. Sends
/// again the consent the server has not heard of. Runs also while recording is
/// switched off, so walks already sent off, and a withdrawal, still go. When
/// closing S29.07 leaves a walk, it asks the user about it.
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
  late final StreamSubscription<void> _resumes;
  String? _uid;
  bool _known = false;
  bool _asking = false;

  /// Account changes run one after another, so walks are deleted before the
  /// next account's are sent.
  Future<void> _tail = Future.value();

  @override
  void initState() {
    super.initState();
    _collector = ref.read(walkCollectorProvider.notifier);
    _engine = ref.read(walkSyncEngineProvider);
    _store = ref.read(walkStoreProvider);
    _resumes = ref.read(appResumeSignalProvider).stream.listen((_) {
      if (_uid case final uid?) _syncConsent(uid);
    });
    ref.listenManual(authStateProvider, (_, next) {
      if (next.isLoading || next.hasError || !next.hasValue) return;
      final uid = next.value?.uid;
      if (_known && uid == _uid) return;
      _switchTo(uid);
    }, fireImmediately: true);
    ref.listenManual(walkSessionFinishedProvider, (_, next) {
      if (next.value case final item?) unawaited(_guarded(() => _ask(item)));
    });
  }

  @override
  void dispose() {
    unawaited(_resumes.cancel());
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
      _syncConsent(uid);
      if (ref.read(walkConsentProvider(uid)) == WalkConsent.denied) {
        // The app may have been killed while the switch was deleting them.
        await _guarded(() => _collector.drop(uid, everything: false));
        if (!mounted || _uid != uid) return;
      }
      _engine.start(uid);
      await _guarded(() => _engine.resume(uid));
      // May ask the server, which the next account must not wait for.
      unawaited(_guarded(() => _finishEarlier(uid)));
    });
  }

  void _syncConsent(String uid) =>
      unawaited(ref.read(walkConsentProvider(uid).notifier).sync());

  Future<void> _drop(String uid) => _collector.drop(uid, everything: true);

  /// Walks an earlier run did not get to delete.
  Future<void> _dropOthers() async {
    final owners = {for (final i in await _store.listAll()) i.ownerUid};
    for (final owner in owners) {
      if (mounted && owner != _uid) await _drop(owner);
    }
  }

  /// Not asked now, the walk waits in S29.16; it is not asked about later.
  Future<void> _ask(WalkItem finished) async {
    final gate = ref.read(walkPromptGateProvider);
    if (_asking || !gate.allows(finished)) return;
    _asking = true;
    try {
      final item = await _store.read(finished.clientId);
      final track = await _store.track(finished.clientId);
      if (!mounted || item == null || track == null) return;
      if (item.ownerUid != _uid || !gate.allows(item)) return;
      final delegate = ref.read(routerProvider).routerDelegate;
      final navigator = delegate.navigatorKey.currentState;
      if (navigator == null || _hasPopup(navigator)) return;
      if (!walkPromptFits(delegate.state.matchedLocation)) return;
      await gate.asked(item.ownerUid);
      if (!mounted || !navigator.mounted) return;
      await showWalkPrompt(navigator.context, ref, item: item, track: track);
    } finally {
      _asking = false;
    }
  }

  /// A sheet or a dialog is open.
  static bool _hasPopup(NavigatorState navigator) {
    var popup = false;
    navigator.popUntil((route) {
      popup = route is PopupRoute;
      return true;
    });
    return popup;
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
