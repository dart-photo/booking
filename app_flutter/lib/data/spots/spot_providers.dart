// lib/data/spots/spot_providers.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/spots/http_spot_repository.dart';
import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/events/event_summary.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_repository.dart';
import 'package:photobooking/data/spots/spot_rules.dart';
import 'package:photobooking/data/spots/spot_shape.dart';
import 'package:photobooking/data/spots/spot_shape_tiles.dart';
import 'package:photobooking/data/spots/spot_signal_sender.dart';
import 'package:photobooking/features/explore/location_controller.dart';

final spotRepositoryProvider = Provider<SpotRepository>(
  (ref) => HttpSpotRepository(
    ref.watch(apiClientProvider),
    onHotList: ref.read(spotSignalSenderProvider).startList,
  ),
);

/// Spot signals (be#62) go to the API. It sends what is queued when the app
/// is paused (and every 10 s otherwise).
final spotSignalSenderProvider = Provider<SpotSignalSender>((ref) {
  final sender = SpotSignalSender(ref.watch(apiClientProvider));
  final observer = _FlushOnPause(sender);
  // Unit tests without a binding have no lifecycle to follow.
  WidgetsBinding? binding;
  try {
    binding = WidgetsBinding.instance;
    binding.addObserver(observer);
  } catch (_) {
    binding = null;
  }
  ref.onDispose(() {
    binding?.removeObserver(observer);
    sender.dispose();
  });
  return sender;
});

class _FlushOnPause with WidgetsBindingObserver {
  _FlushOnPause(this._sender);
  final SpotSignalSender _sender;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _sender.flush();
  }
}

final spotRegionProvider = Provider<String>((ref) {
  final loc = ref.watch(locationControllerProvider);
  return regionForLocation(
        areaId: loc.area?.id,
        lat: loc.location?.lat,
        lng: loc.location?.lng,
      ) ??
      'all';
});

/// Region ranking entries; cached per session (not autoDispose).
final hotSpotsProvider = FutureProvider.family<List<SpotEntry>, String>((
  ref,
  key,
) async {
  final repo = ref.watch(spotRepositoryProvider);
  // A rough area (about 1.2 km), never coordinates; null without an origin.
  final geohash6 = ref.watch(
    exploreResolutionProvider.select((r) => r.origin?.geohash6),
  );
  return repo.hot(key, geohash6: geohash6);
});

/// All active spots; cached per session (not autoDispose).
final spotDirectoryProvider = FutureProvider<List<SpotEntry>>((ref) async {
  final repo = ref.watch(spotRepositoryProvider);
  return repo.directory();
});

final spotProvider = FutureProvider.autoDispose.family<Spot?, String>((
  ref,
  spotId,
) async {
  final repo = ref.watch(spotRepositoryProvider);
  return repo.spot(spotId);
});

/// The spot shapes of one map tile (be#175), kept for 5 minutes so moving the
/// map back and forth asks once. A failed tile is not kept: the next camera
/// stop asks again.
final spotShapeTileProvider = FutureProvider.autoDispose
    .family<List<SpotShape>, ShapeTile>((ref, tile) async {
      final link = ref.keepAlive();
      Timer? expiry;
      ref.onDispose(() => expiry?.cancel());
      try {
        final shapes = await ref
            .watch(spotRepositoryProvider)
            .shapesInTile(tile.x, tile.y);
        if (ref.mounted) expiry = Timer(spotShapeTileTtl, link.close);
        return shapes;
      } catch (_) {
        link.close();
        rethrow;
      }
    }, retry: (_, _) => null);

const spotShapeTileTtl = Duration(minutes: 5);

final spotSchedulesAtProvider = FutureProvider.autoDispose
    .family<List<SpotSchedule>, String>((ref, spotId) async {
      final repo = ref.watch(spotRepositoryProvider);
      return repo.openSchedulesAt(spotId);
    });

final spotOffersAtProvider = FutureProvider.autoDispose
    .family<List<SlotOffer>, String>((ref, spotId) async {
      final repo = ref.watch(spotRepositoryProvider);
      return repo.openOffersAt(spotId);
    });

final spotDayProvider = FutureProvider.autoDispose
    .family<SpotDay?, ({String scheduleId, String day})>((ref, arg) async {
      final repo = ref.watch(spotRepositoryProvider);
      return repo.spotDay(arg.scheduleId, arg.day);
    });

final spotEventsProvider = FutureProvider.autoDispose
    .family<List<EventSummary>, String>((ref, spotId) async {
      final repo = ref.watch(spotRepositoryProvider);
      return repo.eventsAt(spotId);
    });

final mySpotSchedulesProvider = StreamProvider.autoDispose
    .family<List<SpotSchedule>, String>((ref, uid) {
      final repo = ref.watch(spotRepositoryProvider);
      return repo.watchMine(uid);
    });

final mySlotOffersProvider = StreamProvider.autoDispose
    .family<List<SlotOffer>, String>((ref, uid) {
      final repo = ref.watch(spotRepositoryProvider);
      return repo.watchMyOffers(uid);
    });

final spotPhotographerSummariesProvider = FutureProvider.autoDispose
    .family<Map<String, PhotographerSummary>, String>((ref, key) async {
      if (key.isEmpty) return const {};
      final uids = key.split(',').where((id) => id.isNotEmpty).toList();
      final repo = ref.watch(photographerRepositoryProvider);
      return repo.summaries(uids);
    });
