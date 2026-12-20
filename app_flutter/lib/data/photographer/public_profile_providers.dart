import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/photographer/http_public_profile_repository.dart';
import 'package:photobooking/data/photographer/public_profile.dart';

final publicProfileRepositoryProvider = Provider<PublicProfileRepository>(
  (ref) => HttpPublicProfileRepository(
    ref.watch(apiClientProvider),
    photographers: ref.watch(photographerRepositoryProvider),
  ),
);

/// S03.01's profile, read once per visit (pull the screen again to refresh;
/// the owner's edits invalidate it on return).
final photographerProfileProvider = FutureProvider.autoDispose
    .family<PhotographerProfile?, String>(
      (ref, uid) => ref.watch(publicProfileRepositoryProvider).load(uid),
      retry: (_, _) => null, // show the error state at once, with "Thử lại"
    );
