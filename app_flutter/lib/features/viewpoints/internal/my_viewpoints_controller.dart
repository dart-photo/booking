// lib/features/viewpoints/internal/my_viewpoints_controller.dart
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/sync_engine.dart';
import 'package:photobooking/data/viewpoints/review_queue.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// A row of S29.10 comes from the device queue or from the server.
enum MyRowKind { queued, server }

@immutable
class MyViewpointRow {
  const MyViewpointRow({
    required this.kind,
    required this.title,
    required this.spotName,
    required this.label,
    required this.sub,
    this.rejectReason,
    this.errorText,
    this.thumbUrl,
    this.viewpointId,
    this.clientId,
    this.spotId,
    this.editable = false,
    this.needsFix = false,
    this.waitingPhotos = false,
  });

  final MyRowKind kind;
  final String title;
  final String spotName;

  /// The status chip.
  final String label;

  /// "{spot} · {where it is}".
  final String sub;
  final String? rejectReason;

  /// Why the server refused a queued item (needs-fix rows).
  final String? errorText;
  final String? thumbUrl;
  final String? viewpointId;
  final String? clientId;
  final String? spotId;
  final bool editable;
  final bool needsFix;

  /// A submit waits for the server to finish the photos.
  final bool waitingPhotos;

  /// Where a tap opens: the capture screen, found by the queue's `clientId`
  /// or the server id (the `spot` speeds up the lookup).
  String? get editPath {
    final id = clientId != null && kind == MyRowKind.queued
        ? clientId
        : viewpointId;
    if (id == null || !editable) return null;
    final spot = spotId == null
        ? ''
        : '?spot=${Uri.encodeQueryComponent(spotId!)}';
    return '/internal/viewpoints/${Uri.encodeComponent(id)}/edit$spot';
  }

  /// Key of the row in lists and tests.
  String get key => kind == MyRowKind.queued ? clientId! : viewpointId!;
}

String _day(DateTime instant, DateTime nowUtc, AppLocalizations l) {
  final a = toVn(instant);
  final b = toVn(nowUtc);
  final days = DateTime.utc(
    b.year,
    b.month,
    b.day,
  ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
  if (days <= 0) {
    return '${a.hour.toString().padLeft(2, '0')}:'
        '${a.minute.toString().padLeft(2, '0')}';
  }
  if (days == 1) return l.s2910_yesterday;
  return formatDayMonth(a);
}

String _join(String spot, String rest) => spot.isEmpty ? rest : '$spot · $rest';

String _errorText(QueueError? e, AppLocalizations l) {
  if (e == null) return l.s2910_errGeneric;
  final field = e.field ?? '';
  if (e.code.contains('contact')) return l.s2909_errContact;
  if (e.code == 'photo_failed' || e.code == 'photo_missing') {
    return l.s2909_photoFailed;
  }
  if (e.code == 'conflict') return l.s2910_errConflict;
  if (e.code == 'not_found' ||
      ViewpointStatus.values.any((s) => s.name == e.code)) {
    return l.s2910_errGone;
  }
  if (field.startsWith('name')) return l.s2909_errName;
  if (field.startsWith('description')) return l.s2909_errDescription;
  if (field.startsWith('accessNote')) return l.s2909_errAccess;
  if (field.startsWith('photos')) return l.s2909_errPhotos;
  return l.s2910_errGeneric;
}

MyViewpointRow _queueRow(QueueItem i, DateTime nowUtc, AppLocalizations l) {
  final progress = i.photoProgress;
  final waiting =
      i.state == QueueState.queued &&
      i.step == QueueStep.submit &&
      i.notReadyCount > 0;
  final step = progress != null
      ? l.s2910_stepPhotos(progress.done, progress.total)
      : i.step == QueueStep.submit
      ? l.s2910_stepSubmit
      : l.s2910_stepCreate;
  final fix = i.state == QueueState.needsFix;
  final local = i.state == QueueState.localOnly;
  return MyViewpointRow(
    kind: MyRowKind.queued,
    title: i.fields.name,
    spotName: i.spotName,
    label: fix
        ? l.s2910_statusNeedsFix
        : local
        ? l.s2910_statusDraft
        : l.s2910_statusQueued,
    sub: _join(
      i.spotName,
      fix
          ? _errorText(i.lastError, l)
          : local
          ? _day(i.updatedAt, nowUtc, l)
          : waiting
          ? l.s2910_waitingPhotos
          : step,
    ),
    errorText: fix ? _errorText(i.lastError, l) : null,
    clientId: i.clientId,
    viewpointId: i.viewpointId,
    spotId: i.spotId,
    editable: true,
    needsFix: fix,
    waitingPhotos: waiting,
  );
}

MyViewpointRow _serverRow(
  StaffViewpoint v,
  DateTime nowUtc,
  AppLocalizations l, {
  required bool isAdmin,
  required String spotName,
}) {
  final (label, at) = switch (v.status) {
    ViewpointStatus.draft => (
      l.s2910_statusDraft,
      _day(v.updatedAt, nowUtc, l),
    ),
    ViewpointStatus.submitted => (
      l.s2910_statusSubmitted,
      l.s2910_sentAt(_day(v.updatedAt, nowUtc, l)),
    ),
    ViewpointStatus.rejected => (
      l.s2910_statusRejected,
      _day(v.updatedAt, nowUtc, l),
    ),
    ViewpointStatus.approved => (
      l.s2910_statusApproved,
      l.s2910_approvedAt(formatDayMonth(toVn(v.reviewedAt ?? v.updatedAt))),
    ),
    ViewpointStatus.archived => (
      l.s2910_statusArchived,
      _day(v.updatedAt, nowUtc, l),
    ),
  };
  return MyViewpointRow(
    kind: MyRowKind.server,
    title: v.name,
    spotName: spotName,
    label: label,
    sub: _join(spotName, at),
    rejectReason: v.status == ViewpointStatus.rejected ? v.rejectReason : null,
    thumbUrl: v.photos.isEmpty ? null : v.photos.first.thumbUrl,
    viewpointId: v.id,
    clientId: v.clientId,
    spotId: v.spotId,
    editable: switch (v.status) {
      ViewpointStatus.draft ||
      ViewpointStatus.submitted ||
      ViewpointStatus.rejected => true,
      ViewpointStatus.approved => isAdmin,
      ViewpointStatus.archived => false,
    },
  );
}

/// What S29.10 lists: the device queue first, then the server rows, newest
/// first. A server row whose `clientId` is still queued is the same capture
/// and shows once (as the queue row). [spotNames] maps spot ids to names.
List<MyViewpointRow> mergeRows(
  List<QueueItem> queue,
  List<StaffViewpoint> server, {
  required String uid,
  required bool isAdmin,
  required DateTime nowUtc,
  required AppLocalizations l,
  Map<String, String> spotNames = const {},
}) {
  final mine = [
    for (final i in queue)
      if (i.ownerUid == uid) i,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  final queued = {for (final i in mine) i.clientId};
  final rest = [
    for (final v in server)
      if (v.clientId == null || !queued.contains(v.clientId)) v,
  ]..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  return [
    for (final i in mine) _queueRow(i, nowUtc, l),
    for (final v in rest)
      _serverRow(
        v,
        nowUtc,
        l,
        isAdmin: isAdmin,
        spotName: spotNames[v.spotId] ?? '',
      ),
  ];
}

/// What the banner shows, read from the queue itself (the same rules as the
/// engine's `status`, so the list needs no engine to draw).
SyncStatus syncStatusOfItems(List<QueueItem> items) {
  QueuePause? pause;
  for (final i in items) {
    final p = switch (i.state) {
      QueueState.pausedForbidden => QueuePause.forbidden,
      QueueState.pausedMfa => QueuePause.mfa,
      QueueState.pausedAuth => QueuePause.auth,
      _ => null,
    };
    if (p != null && (pause == null || p.index > pause.index)) pause = p;
  }
  return SyncStatus(
    pending: items
        .where(
          (i) =>
              i.state != QueueState.localOnly && i.state != QueueState.needsFix,
        )
        .length,
    needsFix: items.where((i) => i.state == QueueState.needsFix).length,
    running: false,
    pause: pause,
    waitingPhotos: items.any(
      (i) =>
          i.state == QueueState.queued &&
          i.step == QueueStep.submit &&
          i.notReadyCount > 0,
    ),
  );
}

/// The caller's own viewpoints on the server, 20 per page. Empty (and no
/// staff call) while the slice is off or the account is not a collector.
class MyViewpointsController extends AsyncNotifier<List<StaffViewpoint>> {
  static const pageSize = 20;

  String? _next;
  var _loadingMore = false;

  /// More pages wait on the server.
  bool get hasMore => _next != null;

  @override
  Future<List<StaffViewpoint>> build() async {
    _next = null;
    if (!ref.watch(viewpointsEnabledProvider)) return const [];
    final access = await ref.watch(staffAccessProvider.future);
    if (!access.isCollector) return const [];
    final page = await ref
        .read(staffViewpointsRepositoryProvider)
        .list(mine: true, limit: pageSize);
    _next = page.next;
    return page.items;
  }

  Future<void> loadMore() async {
    final after = _next;
    final current = state.value;
    if (after == null || current == null || _loadingMore) return;
    _loadingMore = true;
    try {
      final page = await ref
          .read(staffViewpointsRepositoryProvider)
          .list(mine: true, after: after, limit: pageSize);
      _next = page.next;
      final known = {for (final v in current) v.id};
      state = AsyncData([
        ...current,
        for (final v in page.items)
          if (!known.contains(v.id)) v,
      ]);
    } on Object {
      // The next scroll asks again; the rows already shown stay.
    } finally {
      _loadingMore = false;
    }
  }

  /// Pull to refresh and app resume: the first page again, rows kept on screen
  /// while it loads.
  Future<void> refresh() async {
    final access = ref.read(staffAccessProvider).value;
    if (!ref.read(viewpointsEnabledProvider) ||
        access == null ||
        !access.isCollector) {
      return;
    }
    try {
      final page = await ref
          .read(staffViewpointsRepositoryProvider)
          .list(mine: true, limit: pageSize);
      _next = page.next;
      state = AsyncData(page.items);
    } on Object {
      // Keep what is shown; the pull indicator ends.
    }
  }
}

final myViewpointsProvider =
    AsyncNotifierProvider.autoDispose<
      MyViewpointsController,
      List<StaffViewpoint>
    >(MyViewpointsController.new);

/// The admin's "Chờ duyệt" queue, oldest first (S29.10 tab, S29.11).
final reviewQueueProvider = FutureProvider.autoDispose<ReviewQueue>((
  ref,
) async {
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null || !ref.watch(viewpointsEnabledProvider)) {
    return const ReviewQueue(reviewable: [], ownBlocked: []);
  }
  final access = await ref.watch(staffAccessProvider.future);
  if (!access.isAdmin) return const ReviewQueue(reviewable: [], ownBlocked: []);
  return loadReviewQueue(
    ref.watch(staffViewpointsRepositoryProvider),
    myUid: uid,
  );
});
