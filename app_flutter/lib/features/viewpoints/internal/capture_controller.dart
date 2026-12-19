// lib/features/viewpoints/internal/capture_controller.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart' show newUlid;
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/media/viewpoint_image_picker.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_item.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/data/viewpoints/viewpoint_rules.dart';

/// What the capture screen was opened for.
@immutable
class CaptureArgs {
  const CaptureArgs({this.spotId, this.viewpointId, this.asReviewer = false});

  /// The spot to collect in; null opens the spot picker (step 0). With
  /// [viewpointId] it only speeds up the lookup.
  final String? spotId;

  /// A server viewpoint id, or the `clientId` of a queued capture, to edit.
  final String? viewpointId;

  /// An admin editing before approval (D21): saved straight to the API.
  final bool asReviewer;

  @override
  bool operator ==(Object other) =>
      other is CaptureArgs &&
      other.spotId == spotId &&
      other.viewpointId == viewpointId &&
      other.asReviewer == asReviewer;

  @override
  int get hashCode => Object.hash(spotId, viewpointId, asReviewer);
}

/// A photo of the capture: a JPEG on the device ([localPath]), or one that is
/// already on the server ([fileId], no [localPath]).
@immutable
class CapturePhoto {
  const CapturePhoto({
    required this.localPath,
    required this.sizeBytes,
    this.headingDeg,
    required this.capturedAt,
    this.fileId,
    this.thumbUrl,
  });

  final String localPath;
  final int sizeBytes;
  final int? headingDeg;
  final DateTime capturedAt;
  final String? fileId;
  final String? thumbUrl;

  /// Already on the server: nothing to upload.
  bool get onServer => localPath.isEmpty && fileId != null;

  @override
  bool operator ==(Object other) =>
      other is CapturePhoto &&
      other.localPath == localPath &&
      other.sizeBytes == sizeBytes &&
      other.headingDeg == headingDeg &&
      other.capturedAt == capturedAt &&
      other.fileId == fileId &&
      other.thumbUrl == thumbUrl;

  @override
  int get hashCode =>
      Object.hash(localPath, sizeBytes, headingDeg, capturedAt, fileId);
}

enum CaptureLoad { loading, ready, failed }

/// Why a photo was not added (shown once).
enum PhotoProblem { unusable, full }

/// What [CaptureController.save] did.
enum SaveOutcome {
  /// In the offline queue; the engine sends it.
  queued,

  /// Kept on the device only ("Lưu nháp" without a photo or a name, D10).
  localOnly,

  /// Not saved: the form has a problem, the item is being sent, or the
  /// server refused it (see [CaptureState.issues] and `saveError`).
  blocked,

  /// An admin edit reached the API (D21).
  updated,
}

const _keep = Object();

@immutable
class CaptureState {
  const CaptureState({
    this.load = CaptureLoad.loading,
    this.spot,
    this.layout,
    this.point,
    this.accuracyM,
    this.quality = FixQuality.none,
    this.pinMoved = false,
    this.gps,
    this.gpsAccuracyM,
    this.headingDeg,
    this.zoneId,
    this.floorCode,
    this.elevationPreview,
    this.duplicate,
    this.approved = const [],
    this.photos = const [],
    this.name = '',
    this.description = '',
    this.bestTimes = const {},
    this.bestMonths = const {},
    this.needsTicket = false,
    this.accessNote = '',
    this.capturedAt,
    this.issues = const [],
    this.attempted = false,
    this.saving = false,
    this.locked = false,
    this.needsStepUp = false,
    this.photoProblem,
    this.saveError,
    this.sentNow = false,
  });

  final CaptureLoad load;
  final ViewpointSpotRef? spot;
  final SpotLayout? layout;

  /// The viewpoint's position: the GPS fix, or where the pin was dragged.
  final MapPoint? point;

  /// Metres, of the fix [point] comes from; null after a drag.
  final int? accuracyM;
  final FixQuality quality;
  final bool pinMoved;

  /// The latest device position (the blue GPS dot), whether or not the pin
  /// follows it.
  final MapPoint? gps;
  final int? gpsAccuracyM;
  final int? headingDeg;
  final String? zoneId;
  final String? floorCode;

  /// `GET /v1/staff/elevation` for [point]: a preview, never sent back.
  final double? elevationPreview;
  final ({String id, String name, double meters})? duplicate;
  final List<({String id, String name, MapPoint point})> approved;
  final List<CapturePhoto> photos;
  final String name;
  final String description;
  final Set<BestTime> bestTimes;
  final Set<int> bestMonths;
  final bool needsTicket;
  final String accessNote;
  final DateTime? capturedAt;

  /// Problems that stop "Gửi duyệt" (all of [validateDraft] with `forSubmit`).
  final List<DraftIssue> issues;

  /// A save was tried: errors of empty required fields show.
  final bool attempted;
  final bool saving;

  /// The queued item may be in the engine's hands: not editable now.
  final bool locked;
  final bool needsStepUp;
  final PhotoProblem? photoProblem;

  /// API error code of a failed admin save.
  final String? saveError;

  /// The last save reached the server before it returned.
  final bool sentNow;

  /// The form as the API wants it; null until there is a position.
  ViewpointFields? fieldsAt(DateTime now, {MapPoint? orAt}) {
    final p = point ?? orAt;
    if (p == null) return null;
    String? text(String s) => s.trim().isEmpty ? null : s.trim();
    return ViewpointFields(
      name: name.trim(),
      description: text(description),
      point: p,
      // A dragged pin has no GPS accuracy.
      accuracyM: pinMoved ? null : accuracyM,
      floorCode: floorCode,
      zoneId: zoneId,
      headingDeg: headingDeg,
      bestTimes: [
        for (final t in BestTime.values)
          if (bestTimes.contains(t)) t,
      ],
      bestMonths: bestMonths.toList()..sort(),
      needsTicket: needsTicket,
      accessNote: text(accessNote),
      capturedAt: capturedAt ?? now,
    );
  }

  bool get canSubmit =>
      load == CaptureLoad.ready &&
      point != null &&
      !saving &&
      !locked &&
      issues.isEmpty;

  CaptureState copyWith({
    CaptureLoad? load,
    Object? spot = _keep,
    Object? layout = _keep,
    Object? point = _keep,
    Object? accuracyM = _keep,
    FixQuality? quality,
    bool? pinMoved,
    Object? gps = _keep,
    Object? gpsAccuracyM = _keep,
    Object? headingDeg = _keep,
    Object? zoneId = _keep,
    Object? floorCode = _keep,
    Object? elevationPreview = _keep,
    Object? duplicate = _keep,
    List<({String id, String name, MapPoint point})>? approved,
    List<CapturePhoto>? photos,
    String? name,
    String? description,
    Set<BestTime>? bestTimes,
    Set<int>? bestMonths,
    bool? needsTicket,
    String? accessNote,
    Object? capturedAt = _keep,
    List<DraftIssue>? issues,
    bool? attempted,
    bool? saving,
    bool? locked,
    bool? needsStepUp,
    Object? photoProblem = _keep,
    Object? saveError = _keep,
    bool? sentNow,
  }) => CaptureState(
    load: load ?? this.load,
    spot: identical(spot, _keep) ? this.spot : spot as ViewpointSpotRef?,
    layout: identical(layout, _keep) ? this.layout : layout as SpotLayout?,
    point: identical(point, _keep) ? this.point : point as MapPoint?,
    accuracyM: identical(accuracyM, _keep) ? this.accuracyM : accuracyM as int?,
    quality: quality ?? this.quality,
    pinMoved: pinMoved ?? this.pinMoved,
    gps: identical(gps, _keep) ? this.gps : gps as MapPoint?,
    gpsAccuracyM: identical(gpsAccuracyM, _keep)
        ? this.gpsAccuracyM
        : gpsAccuracyM as int?,
    headingDeg: identical(headingDeg, _keep)
        ? this.headingDeg
        : headingDeg as int?,
    zoneId: identical(zoneId, _keep) ? this.zoneId : zoneId as String?,
    floorCode: identical(floorCode, _keep)
        ? this.floorCode
        : floorCode as String?,
    elevationPreview: identical(elevationPreview, _keep)
        ? this.elevationPreview
        : elevationPreview as double?,
    duplicate: identical(duplicate, _keep)
        ? this.duplicate
        : duplicate as ({String id, String name, double meters})?,
    approved: approved ?? this.approved,
    photos: photos ?? this.photos,
    name: name ?? this.name,
    description: description ?? this.description,
    bestTimes: bestTimes ?? this.bestTimes,
    bestMonths: bestMonths ?? this.bestMonths,
    needsTicket: needsTicket ?? this.needsTicket,
    accessNote: accessNote ?? this.accessNote,
    capturedAt: identical(capturedAt, _keep)
        ? this.capturedAt
        : capturedAt as DateTime?,
    issues: issues ?? this.issues,
    attempted: attempted ?? this.attempted,
    saving: saving ?? this.saving,
    locked: locked ?? this.locked,
    needsStepUp: needsStepUp ?? this.needsStepUp,
    photoProblem: identical(photoProblem, _keep)
        ? this.photoProblem
        : photoProblem as PhotoProblem?,
    saveError: identical(saveError, _keep)
        ? this.saveError
        : saveError as String?,
    sentNow: sentNow ?? this.sentNow,
  );
}

/// How long [CaptureController.save] waits for the queue to send the item
/// before it settles for "Đã lưu, sẽ gửi khi có mạng". Tests set it to zero.
final captureSentWaitProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 3),
);

/// An unknown spot radius (the spot could not be loaded for an offline edit):
/// the range check is left to the server.
const _unknownRadiusM = 1000000;

const _elevationDebounce = Duration(milliseconds: 600);
const _recentFixes = 12;

typedef ExifQuestion = Future<bool> Function(int meters);

final captureControllerProvider = NotifierProvider.autoDispose
    .family<CaptureController, CaptureState, CaptureArgs>(
      CaptureController.new,
    );

/// The state of S29.09: where the viewpoint is (GPS fix, or the pin the user
/// dragged), the shooting direction, the photos and the form; and the save
/// that puts it in the offline queue (or, for an admin edit, on the API).
class CaptureController extends Notifier<CaptureState> {
  CaptureController(this.args);

  final CaptureArgs args;

  final _recent = <LocationFix>[];
  final _temps = <String>{};
  // Existing queue photos by file path, to keep their upload progress.
  final _queued = <String, QueuedPhoto>{};
  QueueItem? _item;
  StaffViewpoint? _row;
  int? _version;
  int? _liveHeading;
  bool _followGps = true;
  bool _zoneManual = false;
  bool _started = false;
  Timer? _elevationTimer;

  DateTime get _now => ref.read(clockProvider)().toUtc();

  @override
  CaptureState build() {
    ref.onDispose(() {
      _elevationTimer?.cancel();
      for (final path in _temps) {
        try {
          File(path).deleteSync();
        } on Object {
          // Already moved into the queue, or gone.
        }
      }
    });
    return const CaptureState();
  }

  // ---- loading -----------------------------------------------------------

  /// Opens the spot (or the viewpoint to edit); safe to call again after a
  /// failure or a step-up.
  Future<void> load() async {
    if (_started) return;
    final id = args.viewpointId;
    final spotId = args.spotId;
    if (id == null && spotId == null) {
      // Step 0: the spot picker. After a step-up the picked spot loads again.
      final picked = state.spot;
      if (picked != null) await selectSpot(picked);
      return;
    }
    _started = true;
    state = state.copyWith(load: CaptureLoad.loading, needsStepUp: false);
    try {
      if (id != null) {
        await _loadEdit(id);
      } else {
        final spot = await ref.read(spotProvider(spotId!).future);
        if (spot == null) {
          _fail();
          return;
        }
        await _loadSpot(
          ViewpointSpotRef(
            id: spot.id,
            name: spot.name,
            center: MapPoint(lat: spot.lat, lng: spot.lng),
            radiusM: spot.radiusM,
          ),
        );
      }
    } on ApiException catch (e) {
      if (e.code == 'mfa_required') {
        _started = false;
        state = state.copyWith(needsStepUp: true);
      } else {
        _fail();
      }
    } on Object {
      _fail();
    }
  }

  void _fail() {
    _started = false;
    state = state.copyWith(load: CaptureLoad.failed);
  }

  /// Step 0: the collector picked [spot] from the list.
  Future<void> selectSpot(ViewpointSpotRef spot) async {
    _started = true;
    state = state.copyWith(load: CaptureLoad.loading, needsStepUp: false);
    try {
      await _loadSpot(spot);
    } on ApiException catch (e) {
      if (e.code == 'mfa_required') {
        _started = false;
        state = state.copyWith(needsStepUp: true, spot: spot);
      } else {
        _fail();
      }
    } on Object {
      _fail();
    }
  }

  void clearStepUp() => state = state.copyWith(needsStepUp: false);

  Future<void> _loadSpot(ViewpointSpotRef spot) async {
    final api = ref.read(staffViewpointsRepositoryProvider);
    SpotLayout? layout;
    try {
      layout = await api.layout(spot.id);
    } on ApiException catch (e) {
      if (e.code == 'mfa_required') rethrow;
    } on Object {
      // Offline: the copy of the public map below.
    }
    SpotViewpoints? snapshot;
    Future<SpotViewpoints?> publicCopy() async => snapshot ??= await ref
        .read(viewpointsRepositoryProvider)
        .watchSpot(spot.id)
        .first
        .timeout(const Duration(seconds: 2), onTimeout: () => null)
        .catchError((Object _) => null);
    layout ??= (await publicCopy())?.layout;
    final approved = <({String id, String name, MapPoint point})>[];
    try {
      String? after;
      do {
        final page = await api.listSpot(
          spot.id,
          status: ViewpointStatus.approved,
          after: after,
        );
        for (final v in page.items) {
          approved.add((id: v.id, name: v.name, point: v.point));
        }
        after = page.next;
      } while (after != null && approved.length < 400);
    } on ApiException catch (e) {
      if (e.code == 'mfa_required') rethrow;
      approved.clear();
      for (final v in (await publicCopy())?.viewpoints ?? const []) {
        approved.add((id: v.id, name: v.name, point: v.point));
      }
    } on Object {
      approved.clear();
      for (final v in (await publicCopy())?.viewpoints ?? const []) {
        approved.add((id: v.id, name: v.name, point: v.point));
      }
    }
    state = state.copyWith(
      load: CaptureLoad.ready,
      spot: spot,
      layout:
          layout ??
          SpotLayout(
            spotId: spot.id,
            zones: const [],
            floors: const [],
            paths: const [],
            attribution: '',
          ),
      approved: approved,
      capturedAt: state.capturedAt ?? _now,
    );
    _derive();
  }

  Future<void> _loadEdit(String id) async {
    final uid = ref.read(authRepositoryProvider).currentUser?.uid;
    final store = ref.read(viewpointQueueStoreProvider);
    QueueItem? queued;
    if (uid != null) {
      for (final i in await store.list(uid)) {
        if (i.clientId == id || i.viewpointId == id) {
          queued = i;
          break;
        }
      }
    }
    final serverId = queued == null ? id : queued.viewpointId;
    final spotId = queued?.spotId ?? args.spotId;
    StaffViewpoint? row;
    if (serverId != null) {
      try {
        row = await _findRow(serverId, spotId);
      } on ApiException catch (e) {
        if (e.code == 'mfa_required') rethrow;
        // Offline: the stored copy is all there is.
      } on Object {
        // Same.
      }
    }
    if (queued == null && row == null) {
      _fail();
      return;
    }
    _item = queued;
    _row = row;
    // The version a PATCH must carry: the server's now, else the stored one.
    _version = row?.version ?? queued?.version;
    final f = queued?.fields;
    final point = f?.point ?? row!.point;
    final spotKey = queued?.spotId ?? row!.spotId;
    ViewpointSpotRef spot;
    try {
      final s = await ref.read(spotProvider(spotKey).future);
      spot = s == null
          ? throw StateError('no spot')
          : ViewpointSpotRef(
              id: s.id,
              name: s.name,
              center: MapPoint(lat: s.lat, lng: s.lng),
              radiusM: s.radiusM,
            );
    } on Object {
      spot = ViewpointSpotRef(
        id: spotKey,
        name: queued?.spotName ?? '',
        center: point,
        radiusM: _unknownRadiusM,
      );
    }
    _followGps = false;
    _zoneManual = true;
    final heading = f?.headingDeg ?? row?.headingDeg;
    final accuracy = f?.accuracyM ?? row?.accuracyM?.round();
    final photos = <CapturePhoto>[];
    if (queued != null) {
      for (final p in queued.keptPhotos) {
        photos.add(
          CapturePhoto(
            localPath: '',
            sizeBytes: 0,
            headingDeg: p.headingDeg,
            capturedAt: p.capturedAt,
            fileId: p.fileId,
            thumbUrl: _thumbOf(row, p.fileId),
          ),
        );
      }
      for (final p in queued.photos) {
        final path = store.photoFile(queued, p).path;
        _queued[path] = p;
        photos.add(
          CapturePhoto(
            localPath: path,
            sizeBytes: p.sizeBytes,
            headingDeg: p.headingDeg,
            capturedAt: p.capturedAt,
            fileId: p.fileId,
          ),
        );
      }
    } else {
      for (final p in row!.photos) {
        photos.add(
          CapturePhoto(
            localPath: '',
            sizeBytes: 0,
            headingDeg: p.headingDeg,
            capturedAt: p.capturedAt,
            fileId: p.fileId,
            thumbUrl: p.thumbUrl,
          ),
        );
      }
    }
    state = state.copyWith(
      spot: spot,
      point: point,
      accuracyM: accuracy,
      quality: accuracy == null
          ? FixQuality.none
          : accuracy <= ViewpointLimits.goodAccuracyM
          ? FixQuality.good
          : FixQuality.weak,
      headingDeg: heading,
      zoneId: f?.zoneId ?? row?.zoneId,
      floorCode: f?.floorCode ?? row?.floorCode,
      photos: photos,
      name: f?.name ?? row!.name,
      description: f?.description ?? row?.description ?? '',
      bestTimes: {...(f?.bestTimes ?? row!.bestTimes)},
      bestMonths: {...(f?.bestMonths ?? row!.bestMonths)},
      needsTicket: f?.needsTicket ?? row!.needsTicket,
      accessNote: f?.accessNote ?? row?.accessNote ?? '',
      capturedAt: f?.capturedAt ?? row!.capturedAt,
      // A queued item the engine may be sending must not be rewritten under
      // it; only items it skips (needs a fix, kept on the device, paused)
      // are editable.
      locked: queued != null && queued.state == QueueState.queued,
    );
    await _loadSpot(spot);
    _scheduleElevation();
  }

  String? _thumbOf(StaffViewpoint? row, String fileId) {
    for (final p in row?.photos ?? const <StaffPhoto>[]) {
      if (p.fileId == fileId) return p.thumbUrl;
    }
    return null;
  }

  Future<StaffViewpoint?> _findRow(String id, String? spotId) async {
    final api = ref.read(staffViewpointsRepositoryProvider);
    Future<StaffViewpoint?> scan(
      Future<ViewpointPage<StaffViewpoint>> Function(String? after) page,
    ) async {
      String? after;
      for (var i = 0; i < 20; i++) {
        final p = await page(after);
        for (final r in p.items) {
          if (r.id == id) return r;
        }
        after = p.next;
        if (after == null) break;
      }
      return null;
    }

    if (spotId != null) {
      final r = await scan((a) => api.listSpot(spotId, after: a));
      if (r != null) return r;
    }
    return await scan((a) => api.list(mine: true, after: a)) ??
        await scan((a) => api.list(after: a));
  }

  // ---- position and direction ---------------------------------------------

  /// A GPS fix from the device stream.
  void onFix(LocationFix f) {
    _recent
      ..add(f)
      ..removeRange(
        0,
        _recent.length > _recentFixes ? _recent.length - _recentFixes : 0,
      );
    final now = _now;
    final gps = MapPoint(lat: f.lat, lng: f.lng);
    state = state.copyWith(gps: gps, gpsAccuracyM: f.accuracyM.round());
    final choice = chooseFix(_recent, now);
    final best = choice.fix;
    if (best == null || !_followGps || state.pinMoved) {
      return;
    }
    state = state.copyWith(
      point: MapPoint(lat: best.lat, lng: best.lng),
      accuracyM: best.accuracyM.round(),
      quality: choice.quality,
      capturedAt: state.capturedAt ?? now,
    );
    _derive();
    _scheduleElevation();
  }

  /// A compass reading; the first one becomes the shooting direction, later
  /// ones only on [recaptureHeading].
  void onHeading(int? deg) {
    if (deg == null) return;
    _liveHeading = deg;
    if (state.headingDeg == null) {
      state = state.copyWith(headingDeg: deg);
    }
  }

  void recaptureHeading() {
    final h = _liveHeading;
    if (h != null) state = state.copyWith(headingDeg: h);
  }

  /// The user moved the map under the centre pin: its position, with no GPS
  /// accuracy (the app sends none).
  void dragPinTo(MapPoint p) {
    state = state.copyWith(point: p, accuracyM: null, pinMoved: true);
    _derive();
    _scheduleElevation();
  }

  void setZone(String? id) {
    _zoneManual = true;
    state = state.copyWith(zoneId: id);
    _derive();
  }

  void setFloor(String? code) {
    state = state.copyWith(floorCode: code);
    _derive();
  }

  void _scheduleElevation() {
    _elevationTimer?.cancel();
    final p = state.point;
    if (p == null) return;
    _elevationTimer = Timer(_elevationDebounce, () async {
      try {
        final r = await ref.read(staffViewpointsRepositoryProvider).elevation([
          p,
        ]);
        if (r.isNotEmpty && r.first != null && state.point == p) {
          state = state.copyWith(elevationPreview: r.first);
        }
      } on Object {
        // A preview only; the server looks the elevation up on save.
      }
    });
  }

  // ---- form ----------------------------------------------------------------

  void setName(String v) => _form((s) => s.copyWith(name: v));
  void setDescription(String v) => _form((s) => s.copyWith(description: v));
  void setAccessNote(String v) => _form((s) => s.copyWith(accessNote: v));
  void setNeedsTicket(bool v) => _form((s) => s.copyWith(needsTicket: v));

  void toggleBestTime(BestTime t) => _form(
    (s) => s.copyWith(
      bestTimes: s.bestTimes.contains(t)
          ? ({...s.bestTimes}..remove(t))
          : {...s.bestTimes, t},
    ),
  );

  void toggleMonth(int m) => _form(
    (s) => s.copyWith(
      bestMonths: s.bestMonths.contains(m)
          ? ({...s.bestMonths}..remove(m))
          : {...s.bestMonths, m},
    ),
  );

  void _form(CaptureState Function(CaptureState) f) {
    state = f(state);
    _derive();
  }

  /// Recomputes what follows from the position and the form: the zone to
  /// suggest, the duplicate warning, and the problems.
  void _derive() {
    var s = state;
    final p = s.point;
    final spot = s.spot;
    final layout = s.layout;
    if (p != null && layout != null) {
      if (!_zoneManual && layout.floors.isEmpty) {
        s = s.copyWith(zoneId: suggestZone(p, layout.zones)?.id);
      }
      s = s.copyWith(
        duplicate: nearestApproved(p, [
          for (final a in s.approved)
            if (a.id != _row?.id) a,
        ]),
      );
    }
    // Before the first position the text rules still apply (the range check
    // waits for a position).
    final fields = s.fieldsAt(_now, orAt: spot?.center);
    if (fields != null && spot != null && layout != null) {
      s = s.copyWith(
        issues: validateDraft(
          fields,
          spot: spot,
          layout: layout,
          photoCount: s.photos.length,
          forSubmit: true,
        ).where((i) => p != null || i != DraftIssue.outsideSpot).toList(),
      );
    } else {
      s = s.copyWith(issues: const []);
    }
    state = s;
  }

  // ---- photos ----------------------------------------------------------------

  void clearPhotoProblem() => state = state.copyWith(photoProblem: null);

  Future<void> addFromCamera() async {
    if (state.photos.length >= ViewpointLimits.photosMax) {
      state = state.copyWith(photoProblem: PhotoProblem.full);
      return;
    }
    // The way the phone points when the camera opens, not after it closes.
    final heading = _liveHeading ?? state.headingDeg;
    final picked = await ref.read(imagePickerProvider).takePhoto();
    if (picked == null) return;
    await _add(picked, heading: heading);
  }

  Future<void> addFromGallery({ExifQuestion? ask}) async {
    final room = ViewpointLimits.photosMax - state.photos.length;
    if (room <= 0) {
      state = state.copyWith(photoProblem: PhotoProblem.full);
      return;
    }
    final picked = await ref
        .read(viewpointImagePickerProvider)
        .pickImages(max: room);
    for (final p in picked) {
      if (state.photos.length >= ViewpointLimits.photosMax) {
        state = state.copyWith(photoProblem: PhotoProblem.full);
        break;
      }
      final here = state.point;
      if (here != null && ask != null) {
        final far = await _exifDistance(p, here);
        if (far != null &&
            far > ViewpointLimits.exifMismatchM &&
            !await ask(far.round())) {
          continue;
        }
      }
      await _add(p);
    }
  }

  Future<double?> _exifDistance(PickedImage p, MapPoint here) async {
    try {
      // Read from the original by the picker: the pre-pass would strip it.
      final at = p.exifGps;
      return at == null ? null : distanceM(at, here);
    } on Object {
      return null;
    }
  }

  Future<void> _add(PickedImage picked, {int? heading}) async {
    try {
      final c = await ref
          .read(imageCompressorProvider)
          .compress(picked, ImagePurpose.viewpointPhoto);
      if (c.sizeBytes > ViewpointLimits.photoMaxBytes) {
        throw const ImageCompressException(ImageCompressError.tooLarge);
      }
      if (picked.path != c.path) _temps.add(c.path);
      // The compressor may hand the picked file back; it is the app's to
      // delete only when it is the compressor's own output.
      _temps.add(c.path);
      state = state.copyWith(
        photos: [
          ...state.photos,
          CapturePhoto(
            localPath: c.path,
            sizeBytes: c.sizeBytes,
            headingDeg: heading,
            capturedAt: _now,
          ),
        ],
      );
      _derive();
    } on ImageCompressException {
      state = state.copyWith(photoProblem: PhotoProblem.unusable);
    }
  }

  void removePhoto(int i) {
    if (i < 0 || i >= state.photos.length) return;
    final gone = state.photos[i];
    state = state.copyWith(photos: [...state.photos]..removeAt(i));
    _temps.remove(gone.localPath);
    if (gone.localPath.isNotEmpty && !_queued.containsKey(gone.localPath)) {
      try {
        File(gone.localPath).deleteSync();
      } on Object {
        // Gone already.
      }
    }
    _derive();
  }

  // ---- save ------------------------------------------------------------------

  /// "Gửi duyệt" ([submit]) or "Lưu nháp": puts the capture in the offline
  /// queue and pokes the engine. A "Lưu nháp" without a photo or a valid name
  /// stays on the device (D10). An admin edit before approval goes straight
  /// to the API (D21).
  Future<SaveOutcome> save({required bool submit}) async {
    final s = state;
    final spot = s.spot;
    final layout = s.layout;
    final fields = s.fieldsAt(_now);
    state = s.copyWith(attempted: true, saveError: null);
    if (s.saving ||
        s.locked ||
        spot == null ||
        layout == null ||
        fields == null) {
      return SaveOutcome.blocked;
    }
    final issues = validateDraft(
      fields,
      spot: spot,
      layout: layout,
      photoCount: s.photos.length,
      forSubmit: submit,
    );
    if (issues.isNotEmpty) {
      state = state.copyWith(issues: issues);
      return SaveOutcome.blocked;
    }
    state = state.copyWith(saving: true, sentNow: false);
    try {
      if (args.asReviewer) return await _saveAsReviewer(fields);
      return await _enqueue(fields, spot, submit: submit);
    } finally {
      state = state.copyWith(saving: false);
    }
  }

  Future<SaveOutcome> _saveAsReviewer(ViewpointFields fields) async {
    final row = _row;
    if (row == null) return SaveOutcome.blocked;
    try {
      await ref.read(staffViewpointsRepositoryProvider).update(row.id, fields, [
        for (final p in state.photos)
          if (p.fileId != null)
            PhotoRef(
              fileId: p.fileId!,
              headingDeg: p.headingDeg,
              capturedAt: p.capturedAt,
            ),
      ], version: _version ?? row.version);
      return SaveOutcome.updated;
    } on ApiException catch (e) {
      if (e.code == 'mfa_required') {
        state = state.copyWith(needsStepUp: true);
      } else {
        final issue = issueFromApi(e);
        state = state.copyWith(
          saveError: e.code,
          issues: issue == null ? null : [...state.issues, issue],
        );
      }
      return SaveOutcome.blocked;
    }
  }

  Future<SaveOutcome> _enqueue(
    ViewpointFields fields,
    ViewpointSpotRef spot, {
    required bool submit,
  }) async {
    final uid = ref.read(authRepositoryProvider).currentUser?.uid;
    if (uid == null) return SaveOutcome.blocked;
    final store = ref.read(viewpointQueueStoreProvider);
    final now = _now;
    final base = _item;
    if (base != null) {
      // Re-read: the engine may have picked the item up since the screen
      // opened.
      final fresh = (await store.list(uid))
          .where((i) => i.clientId == base.clientId)
          .firstOrNull;
      if (fresh == null ||
          fresh.state == QueueState.queued ||
          fresh.updatedAt != base.updatedAt) {
        state = state.copyWith(locked: true);
        return SaveOutcome.blocked;
      }
    }

    // Photos: kept server photos first, then the device ones in order.
    final kept = <PhotoRef>[];
    final files = <File>[];
    final queuedPhotos = <QueuedPhoto>[];
    var n =
        [
          0,
          ...?base?.photos.map((p) => p.n),
          ..._queued.values.map((p) => p.n),
        ].reduce((a, b) => a > b ? a : b) +
        1;
    final keepPaths = <String>{};
    for (final p in state.photos) {
      if (p.onServer) {
        kept.add(
          PhotoRef(
            fileId: p.fileId!,
            headingDeg: p.headingDeg,
            capturedAt: p.capturedAt,
          ),
        );
        continue;
      }
      final old = _queued[p.localPath];
      if (old != null) {
        keepPaths.add(p.localPath);
        queuedPhotos.add(old);
        files.add(File(p.localPath));
      } else {
        queuedPhotos.add(
          QueuedPhoto(
            n: n,
            fileName: 'p$n.jpg',
            sizeBytes: p.sizeBytes,
            headingDeg: p.headingDeg,
            capturedAt: p.capturedAt,
          ),
        );
        files.add(File(p.localPath));
        n++;
      }
    }
    final name = fields.name;
    final serverOk =
        submit ||
        (name.length >= ViewpointLimits.nameMin &&
            kept.length + queuedPhotos.length >= ViewpointLimits.photosMin);
    final itemState = serverOk ? QueueState.queued : QueueState.localOnly;

    final QueueItem item;
    if (base != null) {
      item = base.copyWith(
        fields: fields,
        keptPhotos: kept,
        photos: queuedPhotos,
        submit: submit,
        version: _version,
        clearFrozenBody: true,
        step: QueueStep.photos,
        state: itemState,
        attempts: 0,
        nextAttemptAt: now,
        clearLastError: true,
        notReadyCount: 0,
        updatedAt: now,
      );
    } else {
      final row = _row;
      item = QueueItem(
        clientId: newUlid(),
        ownerUid: uid,
        kind: row == null ? QueueKind.create : QueueKind.edit,
        spotId: spot.id,
        spotName: spot.name,
        viewpointId: row?.id,
        version: _version,
        fields: fields,
        keptPhotos: kept,
        photos: queuedPhotos,
        submit: submit,
        step: QueueStep.photos,
        state: itemState,
        nextAttemptAt: now,
        createdAt: now,
        updatedAt: now,
      );
    }
    await store.enqueue(item, files);
    // Only now that the item is safely on disk: the photos the user removed
    // from a queued item.
    final api = ref.read(staffViewpointsRepositoryProvider);
    for (final entry in _queued.entries) {
      if (keepPaths.contains(entry.key)) continue;
      try {
        await File(entry.key).delete();
      } on Object {
        // Gone already.
      }
      final id = entry.value.fileId;
      if (id != null) {
        try {
          await api.deleteFile(id);
        } on Object {
          // Best effort: an orphan file is cleaned up by the server.
        }
      }
    }
    _temps.removeAll([for (final f in files) f.path]);
    if (itemState == QueueState.queued) {
      ref.read(viewpointSyncEngineProvider).poke();
      final wait = ref.read(captureSentWaitProvider);
      final sent = await _sentWithin(uid, item.clientId, wait);
      state = state.copyWith(sentNow: sent);
      return SaveOutcome.queued;
    }
    return SaveOutcome.localOnly;
  }

  Future<bool> _sentWithin(String uid, String clientId, Duration wait) async {
    if (wait == Duration.zero) return false;
    final done = Completer<bool>();
    final sub = ref.read(viewpointQueueStoreProvider).watch(uid).listen((l) {
      if (!l.any((i) => i.clientId == clientId) && !done.isCompleted) {
        done.complete(true);
      }
    });
    final timer = Timer(wait, () {
      if (!done.isCompleted) done.complete(false);
    });
    try {
      return await done.future;
    } finally {
      timer.cancel();
      await sub.cancel();
    }
  }
}
