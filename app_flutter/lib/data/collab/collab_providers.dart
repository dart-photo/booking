import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/collab/collab_repository.dart';
import 'package:photobooking/data/collab/http_collab_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';

/// The HTTP adapter is rebuilt when the signed-in user changes, so a stale uid
/// never survives sign-out and sign-in.
final collabRepositoryProvider = Provider<CollabRepository>(
  (ref) => HttpCollabRepository(
    ref.watch(apiClientProvider),
    uid: ref.watch(authStateProvider).value?.uid,
    channel: ref.watch(realtimeChannelProvider),
  ),
);
