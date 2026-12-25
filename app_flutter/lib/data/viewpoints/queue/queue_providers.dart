// lib/data/viewpoints/queue/queue_providers.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_store.dart';
import 'package:photobooking/data/viewpoints/queue/sync_engine.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

/// App resumes for the sync engine. The engine is plain Dart (preflight
/// F36): the widget-layer host (Task 7) calls [resumed] from its
/// `AppLifecycleListener(onResume: …)`.
class AppResumeSignal {
  final _resumes = StreamController<void>.broadcast();

  Stream<void> get stream => _resumes.stream;

  void resumed() => _resumes.add(null);

  Future<void> close() => _resumes.close();
}

final appResumeSignalProvider = Provider<AppResumeSignal>((ref) {
  final signal = AppResumeSignal();
  ref.onDispose(signal.close);
  return signal;
});

final viewpointQueueStoreProvider = Provider<ViewpointQueueStore>(
  (ref) => ViewpointQueueStore(ref.watch(appSupportDirProvider)),
);

/// Needs the self-hosted backend (reads [staffViewpointsRepositoryProvider]).
final viewpointSyncEngineProvider = Provider<ViewpointSyncEngine>((ref) {
  final engine = ViewpointSyncEngine(
    api: ref.watch(staffViewpointsRepositoryProvider),
    store: ref.watch(viewpointQueueStoreProvider),
    currentUser: () => ref.read(authRepositoryProvider).currentUser,
    resumes: ref.watch(appResumeSignalProvider).stream,
  );
  ref.onDispose(engine.stop);
  return engine;
});

final queueItemsProvider = StreamProvider.family<List<QueueItem>, String>(
  (ref, uid) => ref.watch(viewpointQueueStoreProvider).watch(uid),
);

final syncStatusProvider = StreamProvider.family<SyncStatus, String>(
  (ref, uid) => ref.watch(viewpointSyncEngineProvider).status(uid),
);
