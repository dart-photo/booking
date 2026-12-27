// lib/data/spot_walks/spot_walk_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/offline_queue/folder_queue_store.dart';
import 'package:photobooking/data/spot_walks/http_spot_walks_repository.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walks_repository.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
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
final walkStoreProvider = Provider<FolderQueueStore<WalkItem>>(
  (ref) => FolderQueueStore(
    ref.watch(appSupportDirProvider),
    folder: 'spot_walks',
    fromJson: WalkItem.fromJson,
  ),
);
