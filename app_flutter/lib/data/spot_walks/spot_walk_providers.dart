// lib/data/spot_walks/spot_walk_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/spot_walks/http_spot_walks_repository.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/queue/walk_sync_engine.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walks_repository.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

final spotWalksRepositoryProvider = Provider<SpotWalksRepository>(
  (ref) => HttpSpotWalksRepository(
    ref.watch(apiClientProvider),
    channel: ref.watch(realtimeChannelProvider),
  ),
);

/// Whether the app offers recording a walk: the `spotWalks` section of
/// `GET /v1/config`, off when it is missing or malformed. Read once per launch
/// like the rest of the config.
final spotWalksEnabledProvider = Provider<bool>(
  (_) => switch (AppConfig.current.section('spotWalks')) {
    {'enabled': true} => true,
    _ => false,
  },
);

/// The first page of the walks of a uid, live.
final mySpotWalksProvider = StreamProvider.autoDispose
    .family<SpotWalkPage, String>(
      (ref, uid) => ref.watch(spotWalksRepositoryProvider).watchMine(uid),
    );

/// The fee rewards of a uid, live.
final myFeeRewardsProvider = StreamProvider.autoDispose
    .family<MyFeeRewards, String>(
      (ref, uid) => ref.watch(spotWalksRepositoryProvider).watchRewards(uid),
    );

/// Whether the maps may keep the walk being made: signed in, the server
/// offers it, and the user agreed to the current text.
final walkCollectAllowedProvider = Provider<bool>((ref) {
  final uid = ref.watch(authStateProvider).value?.uid;
  return uid != null &&
      ref.watch(spotWalksEnabledProvider) &&
      ref.watch(walkConsentProvider(uid)) == WalkConsent.granted;
});

/// The walks kept on this phone, `spot_walks/<clientId>/`.
final walkStoreProvider = Provider<WalkQueueStore>(
  (ref) => WalkQueueStore(ref.watch(appSupportDirProvider)),
);

/// Sends the walks the user asked to send; `SpotWalkHost` runs it.
final walkSyncEngineProvider = Provider<WalkSyncEngine>((ref) {
  final engine = WalkSyncEngine(
    walks: ref.watch(spotWalksRepositoryProvider),
    files: ref.watch(queueFileApiProvider),
    store: ref.watch(walkStoreProvider),
    currentUser: () => ref.read(authRepositoryProvider).currentUser,
    consentSynced: (uid) => ref.read(walkConsentProvider(uid).notifier).sync(),
    now: ref.watch(clockProvider),
    resumes: ref.watch(appResumeSignalProvider).stream,
  );
  ref.onDispose(engine.stop);
  return engine;
});

/// The walks of a uid kept on this phone, oldest first, without the ones
/// whose spot nobody could tell yet.
final localWalksProvider = StreamProvider.autoDispose
    .family<List<WalkItem>, String>(
      (ref, uid) => ref
          .watch(walkStoreProvider)
          .watch(uid)
          .map(
            (items) => [
              for (final i in items)
                if (i.state != WalkItemState.unresolved) i,
            ],
          ),
    );

/// Whether signing a uid out loses a walk the server does not have.
final hasUnsentWalksProvider = Provider.autoDispose.family<bool, String>(
  (ref, uid) => ref.watch(localWalksProvider(uid)).value?.isNotEmpty ?? false,
);
