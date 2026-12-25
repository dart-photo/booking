import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/review/http_review_repository.dart';
import 'package:photobooking/data/review/review.dart';
import 'package:photobooking/data/review/review_repository.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return HttpReviewRepository(
    api: ref.watch(apiClientProvider),
    channel: ref.watch(realtimeChannelProvider),
  );
});

final bookingReviewProvider = StreamProvider.autoDispose
    .family<Review?, String>((ref, bookingId) {
      return ref.watch(reviewRepositoryProvider).watchReview(bookingId);
    });
