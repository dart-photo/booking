// lib/features/viewpoints/internal/review_controller.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/review_queue.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';
import 'package:photobooking/features/viewpoints/internal/my_viewpoints_controller.dart';

/// One viewpoint of the S29.11 walk with what the admin checks it against.
@immutable
class ReviewItem {
  const ReviewItem({
    required this.vp,
    required this.spotName,
    required this.spot,
    required this.layout,
    required this.sender,
    required this.duplicate,
    required this.own,
    required this.blocked,
  });

  final StaffViewpoint vp;
  final String spotName;
  final ViewpointSpotRef spot;
  final SpotLayout layout;
  final StaffMember? sender;

  /// The nearest approved viewpoint within 30 m (a likely duplicate).
  final ({String id, String name, double meters})? duplicate;

  /// The caller submitted it (the edit-before-approval path is hidden, D21).
  final bool own;

  /// The caller may not decide it: the server said so (`reviewableByMe`) or
  /// answered `same_person`.
  final bool blocked;

  ReviewItem copyWith({StaffViewpoint? vp, bool? blocked}) => ReviewItem(
    vp: vp ?? this.vp,
    spotName: spotName,
    spot: spot,
    layout: layout,
    sender: sender,
    duplicate: duplicate,
    own: own,
    blocked: blocked ?? this.blocked,
  );
}

/// What a decision came to.
enum ReviewOutcome { done, blocked, decidedElsewhere }

/// The S29.11 walk: [startId] first (an own blocked row opened from a
/// notification is shown alone first), then the rest oldest first.
class ReviewController extends AsyncNotifier<List<ReviewItem>> {
  ReviewController(this.startId);

  final String? startId;

  /// The item on screen; equal to the length once the walk is over.
  int index = 0;

  @override
  Future<List<ReviewItem>> build() async {
    index = 0;
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null || !ref.watch(viewpointsEnabledProvider)) return const [];
    final access = await ref.watch(staffAccessProvider.future);
    if (!access.isAdmin) return const [];
    final api = ref.read(staffViewpointsRepositoryProvider);
    final queue = await loadReviewQueue(api, myUid: uid);
    return _enrich(api, uid, _walk(queue));
  }

  List<StaffViewpoint> _walk(ReviewQueue q) {
    final id = startId;
    final first = id == null
        ? null
        : [
            ...q.reviewable,
            ...q.ownBlocked,
          ].where((v) => v.id == id).firstOrNull;
    return [
      ?first,
      for (final v in q.reviewable)
        if (v.id != id) v,
    ];
  }

  Future<List<ReviewItem>> _enrich(
    StaffViewpointsRepository api,
    String uid,
    List<StaffViewpoint> walk,
  ) async {
    if (walk.isEmpty) return const [];
    // D20: one members call per session; a failure only loses the names.
    final members = await api
        .staffMembers()
        .then((m) => {for (final x in m) x.uid: x})
        .onError<ApiException>((e, _) {
          if (e.code == 'mfa_required') throw e;
          return const <String, StaffMember>{};
        });
    final bySpot = <String, Future<_SpotInfo>>{};
    for (final v in walk) {
      bySpot.putIfAbsent(v.spotId, () => _spotInfo(api, v));
    }
    final infos = {for (final e in bySpot.entries) e.key: await e.value};
    return [
      for (final v in walk)
        ReviewItem(
          vp: v,
          spotName: infos[v.spotId]!.spot.name,
          spot: infos[v.spotId]!.spot,
          layout: infos[v.spotId]!.layout,
          sender: members[v.createdBy],
          duplicate: nearestApproved(v.point, [
            for (final a in infos[v.spotId]!.approved)
              if (a.id != v.id) a,
          ]),
          own: v.createdBy == uid,
          blocked: !v.reviewableByMe,
        ),
    ];
  }

  Future<_SpotInfo> _spotInfo(
    StaffViewpointsRepository api,
    StaffViewpoint v,
  ) async {
    final spot = await ref.read(spotProvider(v.spotId).future);
    final ref0 = spot == null
        ? ViewpointSpotRef(
            id: v.spotId,
            name: '',
            center: v.point,
            radiusM: 1000000,
          )
        : ViewpointSpotRef(
            id: spot.id,
            name: spot.name,
            center: MapPoint(lat: spot.lat, lng: spot.lng),
            radiusM: spot.radiusM,
          );
    final layout = await api.layout(v.spotId);
    final approved = <({String id, String name, MapPoint point})>[];
    String? after;
    do {
      final page = await api.listSpot(
        v.spotId,
        status: ViewpointStatus.approved,
        after: after,
      );
      for (final a in page.items) {
        approved.add((id: a.id, name: staffName(a), point: a.point));
      }
      after = page.next;
    } while (after != null);
    return _SpotInfo(ref0, layout, approved);
  }

  /// The label a warning names a viewpoint by.
  static String staffName(StaffViewpoint v) => v.shortName ?? v.name;

  List<ReviewItem> get _items => state.value ?? const [];

  /// The item on screen, null after the last one.
  ReviewItem? get current => index < _items.length ? _items[index] : null;

  void _advance() {
    index++;
    state = AsyncData([..._items]);
  }

  /// Moves on without a decision (a blocked item's "Tiếp").
  void next() => _advance();

  Future<ReviewOutcome> approve(String id) =>
      _decide(id, approve: true, reason: null);

  Future<ReviewOutcome> reject(String id, String reason) =>
      _decide(id, approve: false, reason: validateRejectReason(reason));

  Future<ReviewOutcome> _decide(
    String id, {
    required bool approve,
    required String? reason,
  }) async {
    final api = ref.read(staffViewpointsRepositoryProvider);
    try {
      await api.review(id, approve: approve, reason: reason);
    } on ApiException catch (e) {
      if (e.status == 409 && e.code == 'conflict') {
        // Another admin decided it (or the collector changed it) first: read
        // the queue again and go on to the next item.
        ref.invalidate(reviewQueueProvider);
        _advance();
        return ReviewOutcome.decidedElsewhere;
      }
      if (e.code != 'same_person') rethrow;
      final items = [..._items];
      final i = items.indexWhere((x) => x.vp.id == id);
      if (i >= 0) items[i] = items[i].copyWith(blocked: true);
      index++;
      state = AsyncData(items);
      return ReviewOutcome.blocked;
    }
    ref.invalidate(reviewQueueProvider);
    _advance();
    return ReviewOutcome.done;
  }

  /// After "Sửa trước khi duyệt": the admin edit may have removed photos, so
  /// the row on screen is read again.
  Future<void> reloadCurrent() async {
    final cur = current;
    if (cur == null) return;
    final api = ref.read(staffViewpointsRepositoryProvider);
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    final queue = await loadReviewQueue(api, myUid: uid);
    final fresh = [
      ...queue.reviewable,
      ...queue.ownBlocked,
    ].where((v) => v.id == cur.vp.id).firstOrNull;
    if (fresh == null) return;
    final items = [..._items];
    items[index] = cur.copyWith(vp: fresh);
    state = AsyncData(items);
  }
}

class _SpotInfo {
  const _SpotInfo(this.spot, this.layout, this.approved);

  final ViewpointSpotRef spot;
  final SpotLayout layout;
  final List<({String id, String name, MapPoint point})> approved;
}

final reviewControllerProvider = AsyncNotifierProvider.autoDispose
    .family<ReviewController, List<ReviewItem>, String?>(ReviewController.new);
