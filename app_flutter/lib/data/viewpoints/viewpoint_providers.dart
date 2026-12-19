// lib/data/viewpoints/viewpoint_providers.dart
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/backend_config.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/viewpoints/http_staff_viewpoints_repository.dart';
import 'package:photobooking/data/viewpoints/http_viewpoints_repository.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_cache.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

/// Application support directory; overridden in `main.dart`.
final appSupportDirProvider = Provider<Directory>(
  (ref) => throw UnimplementedError(),
);

/// Viewpoints exist only on the self-hosted API.
final viewpointsEnabledProvider = Provider<bool>(
  (ref) => ref.watch(backendConfigProvider).uses(SelfhostedRepo.viewpoints),
);

class _NoViewpointsRepository implements ViewpointsRepository {
  @override
  Stream<SpotViewpoints?> watchSpot(String spotId) => Stream.value(null);
}

final viewpointsRepositoryProvider = Provider<ViewpointsRepository>((ref) {
  if (!ref.watch(viewpointsEnabledProvider)) {
    return _NoViewpointsRepository();
  }
  return HttpViewpointsRepository(
    api: ref.watch(apiClientProvider),
    cache: ViewpointDiskCache(ref.watch(appSupportDirProvider)),
    channel: ref.watch(realtimeChannelProvider),
  );
});

/// Only internal code reads it; throws when the API is not in use.
final staffViewpointsRepositoryProvider = Provider<StaffViewpointsRepository>((
  ref,
) {
  if (!ref.watch(viewpointsEnabledProvider)) {
    throw StateError('viewpoints need the self-hosted backend');
  }
  return HttpStaffViewpointsRepository(api: ref.watch(apiClientProvider));
});

final spotViewpointsProvider = StreamProvider.autoDispose
    .family<SpotViewpoints?, String>(
      (ref, spotId) =>
          ref.watch(viewpointsRepositoryProvider).watchSpot(spotId),
    );
