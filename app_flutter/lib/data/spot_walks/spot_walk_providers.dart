// lib/data/spot_walks/spot_walk_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/config/app_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/spot_walks/http_spot_walks_repository.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walks_repository.dart';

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
