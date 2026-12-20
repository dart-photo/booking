import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/content/cached_photographer_repository.dart';
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/http_photographer_repository.dart';
import 'package:photobooking/data/content/http_post_engagement_repository.dart';
import 'package:photobooking/data/content/http_post_publisher.dart';
import 'package:photobooking/data/content/http_service_repository.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/features/explore/location_controller.dart';

final postRepositoryProvider = Provider<PostRepository>(
  (ref) => HttpPostRepository(ref.watch(apiClientProvider)),
);

final postEngagementRepositoryProvider = Provider<PostEngagementRepository>(
  (ref) => HttpPostEngagementRepository(ref.watch(apiClientProvider)),
);

final cachedPhotographerRepositoryProvider =
    Provider<CachedPhotographerRepository>(
      (ref) => CachedPhotographerRepository(
        HttpPhotographerRepository(
          ref.watch(apiClientProvider),
          // The search cell only (privacy rule), read when candidates are asked for.
          geohash6: () => ref.read(exploreResolutionProvider).origin?.geohash6,
        ),
        clock: ref.watch(clockProvider),
        // Over HTTP the pool is "nearest to the cell": a new area is a new pool.
        poolKey: () => ref.read(exploreResolutionProvider).origin?.geohash6,
      ),
    );

final photographerRepositoryProvider = Provider<PhotographerRepository>(
  (ref) => ref.watch(cachedPhotographerRepositoryProvider),
);

final photographerPoolCacheProvider = Provider<PhotographerPoolCache>(
  (ref) => ref.watch(cachedPhotographerRepositoryProvider),
);

final serviceRepositoryProvider = Provider<ServiceRepository>(
  (ref) => HttpServiceRepository(ref.watch(apiClientProvider)),
);

final postPublisherProvider = Provider<PostPublisher>(
  (ref) => HttpPostPublisher(ref.watch(apiClientProvider)),
);

/// Bumped each time the signed-in user creates a post: the S10.01 publish
/// (`PostComposerController.publish`), the S11.05 event share
/// (`ShareController.share`) and the S05 review shared with photos
/// (`ReviewController.submit(share: true)`). Lists of the user's own posts
/// watch it to re-read (S09.01 grid and counts), because the shell keeps the
/// Hồ sơ tab mounted and nothing else would make them read again.
class OwnPostsChanged extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final ownPostsChangedProvider = NotifierProvider<OwnPostsChanged, int>(
  OwnPostsChanged.new,
);
