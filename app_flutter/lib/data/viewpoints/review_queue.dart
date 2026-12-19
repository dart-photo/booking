// lib/data/viewpoints/review_queue.dart
import 'package:flutter/foundation.dart';

import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

/// The submitted viewpoints an admin sees, oldest first (S29.10 tab and
/// S29.11): [reviewable] can be decided by the caller, [ownBlocked] are the
/// caller's own rows while another admin exists (D19).
@immutable
class ReviewQueue {
  const ReviewQueue({required this.reviewable, required this.ownBlocked});

  final List<StaffViewpoint> reviewable;
  final List<StaffViewpoint> ownBlocked;
}

/// Pages `GET /v1/staff/viewpoints?status=submitted&sort=oldest` to the end
/// and splits on `reviewableByMe` (absent counts as reviewable, D23).
/// [myUid] is kept for callers that need to tell the rows apart.
Future<ReviewQueue> loadReviewQueue(
  StaffViewpointsRepository api, {
  required String myUid,
}) async {
  final reviewable = <StaffViewpoint>[];
  final ownBlocked = <StaffViewpoint>[];
  final seen = <String>{};
  String? after;
  do {
    final page = await api.list(
      status: ViewpointStatus.submitted,
      sort: ListSort.oldest,
      after: after,
    );
    for (final r in page.items) {
      if (!seen.add(r.id)) continue;
      (r.reviewableByMe ? reviewable : ownBlocked).add(r);
    }
    after = page.next;
  } while (after != null);
  return ReviewQueue(reviewable: reviewable, ownBlocked: ownBlocked);
}
