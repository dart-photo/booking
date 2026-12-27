// lib/features/spot_walks/walk_review_controller.dart
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/media/image_compressor.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/queue/walk_queue_store.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/track/walk_track.dart';
import 'package:photobooking/features/explore/location_controller.dart'
    show areasProvider;
import 'package:photobooking/features/spot_walks/walk_copy.dart';

const walkNameMin = 3;
const walkNameMax = 60;
const walkDescriptionMax = 600;

/// One press of a trim button.
const walkTrimStepM = 10.0;

/// The walk [WalkReviewController.build] was asked for, as the user edits it.
@immutable
class WalkReviewState {
  WalkReviewState({
    required this.item,
    required this.track,
    this.photoFile,
    this.areaSuggested = false,
    this.publicPlace = false,
    this.photoBusy = false,
    this.photoFailed = false,
  });

  final WalkItem item;

  /// The whole walk; `item.trimHeadM` and `item.trimTailM` are not cut yet.
  final WalkTrack track;
  final File? photoFile;

  /// The area is the app's guess, not the user's pick.
  final bool areaSuggested;

  /// The user ticked "nơi công cộng"; asked again each time (new spot only).
  final bool publicPlace;

  /// A photo is being chosen or prepared.
  final bool photoBusy;
  final bool photoFailed;

  /// What would be sent.
  late final WalkTrack kept = trimWalk(
    track,
    headM: item.trimHeadM,
    tailM: item.trimTailM,
  );
  late final double totalM = track.lengthM;

  bool get isNew => item.kind == SpotWalkKind.newSpot;
  bool get tooShort => kept.points.length < 2;

  bool get nameLeaks => findContactLeak(item.name ?? '') != null;
  bool get descriptionLeaks => findContactLeak(item.description ?? '') != null;

  bool get _nameFits {
    final n = (item.name ?? '').trim().characters.length;
    return n >= walkNameMin && n <= walkNameMax;
  }

  /// The server refused this very photo: sending it again would not help.
  bool get _photoRefused => walkErrorField(item.lastError) == WalkField.photo;

  bool get canSend =>
      !tooShort &&
      !photoBusy &&
      !_photoRefused &&
      (!isNew ||
          _nameFits &&
              !nameLeaks &&
              !descriptionLeaks &&
              (item.description ?? '').characters.length <=
                  walkDescriptionMax &&
              item.areaCode != null &&
              item.photo != null &&
              publicPlace);

  WalkReviewState copyWith({
    WalkItem? item,
    File? photoFile,
    bool? areaSuggested,
    bool? publicPlace,
    bool? photoBusy,
    bool? photoFailed,
  }) => WalkReviewState(
    item: item ?? this.item,
    track: track,
    photoFile: photoFile ?? this.photoFile,
    areaSuggested: areaSuggested ?? this.areaSuggested,
    publicPlace: publicPlace ?? this.publicPlace,
    photoBusy: photoBusy ?? this.photoBusy,
    photoFailed: photoFailed ?? this.photoFailed,
  );
}

/// The walk of a clientId on S29.15. Null when it does not wait for the user:
/// sent, deleted, expired, or somebody else's.
final walkReviewProvider = AsyncNotifierProvider.autoDispose
    .family<WalkReviewController, WalkReviewState?, String>(
      WalkReviewController.new,
    );

/// Edits a walk before it is sent. Every change is kept on the phone, so
/// closing the screen or the app loses nothing.
class WalkReviewController extends AsyncNotifier<WalkReviewState?> {
  WalkReviewController(this.clientId);

  final String clientId;

  static const _saveAfter = Duration(milliseconds: 400);

  late WalkQueueStore _store;
  Timer? _save;

  /// What [_save] still has to write.
  WalkItem? _dirty;

  @override
  Future<WalkReviewState?> build() async {
    final uid = ref.watch(authStateProvider.select((a) => a.value?.uid));
    final store = _store = ref.watch(walkStoreProvider);
    ref.onDispose(() => unawaited(_flush(store)));
    if (uid == null) return null;
    var item = await store.read(clientId);
    if (item == null || item.ownerUid != uid || !item.state.isEditable) {
      return null;
    }
    final track = await store.track(clientId);
    if (track == null || track.points.length < 2) return null;
    var suggested = false;
    if (item.kind == SpotWalkKind.newSpot && item.areaCode == null) {
      final area = _nearest(await ref.read(areasProvider.future), track);
      if (area != null) {
        suggested = true;
        item = item.copyWith(areaCode: area.id, areaName: area.name);
      }
    }
    final photo = item.photo;
    return WalkReviewState(
      item: item,
      track: track,
      photoFile: photo == null ? null : store.photoFile(item, photo),
      areaSuggested: suggested,
    );
  }

  static AreaOption? _nearest(List<AreaOption> areas, WalkTrack track) {
    final center = GeoBounds.of(track.points.map((p) => p.at)).center;
    AreaOption? best;
    var bestM = double.infinity;
    for (final a in areas) {
      final m = distanceM(center, MapPoint(lat: a.lat, lng: a.lng));
      if (m < bestM) (best, bestM) = (a, m);
    }
    return best;
  }

  void setName(String v) => _edit(WalkField.name, (i) => i.copyWith(name: v));

  void setDescription(String v) =>
      _edit(WalkField.description, (i) => i.copyWith(description: v));

  void setArea(AreaOption area) {
    _edit(
      WalkField.area,
      (i) => i.copyWith(areaCode: area.id, areaName: area.name),
    );
    _set((s) => s.copyWith(areaSuggested: false));
  }

  void setPublicPlace(bool v) => _set((s) => s.copyWith(publicPlace: v));

  /// Cuts [m] metres off the start, at most up to the cut at the end.
  void trimHead(double m) {
    final s = state.value;
    if (s == null) return;
    final max = s.totalM - s.item.trimTailM;
    _edit(null, (i) => i.copyWith(trimHeadM: m.clamp(0, max).toDouble()));
  }

  /// Cuts [m] metres off the end, at most up to the cut at the start.
  void trimTail(double m) {
    final s = state.value;
    if (s == null) return;
    final max = s.totalM - s.item.trimHeadM;
    _edit(null, (i) => i.copyWith(trimTailM: m.clamp(0, max).toDouble()));
  }

  /// Takes ([camera]) or chooses the cover. The one before goes.
  Future<void> pickPhoto({required bool camera}) async {
    if (state.value?.photoBusy ?? true) return;
    _set((s) => s.copyWith(photoBusy: true, photoFailed: false));
    // The camera may be open for long; the screen under it stays mounted.
    final keep = ref.keepAlive();
    final picker = ref.read(imagePickerProvider);
    final compressor = ref.read(imageCompressorProvider);
    try {
      final picked = camera
          ? await picker.takePhoto()
          : (await picker.pickImages(max: 1)).firstOrNull;
      if (picked == null || !ref.mounted) return;
      final jpeg = await compressor.compress(picked, ImagePurpose.spotPhoto);
      if (!ref.mounted) return;
      final file = File(jpeg.path);
      final photo = await _store.setCover(
        clientId,
        file,
        now: ref.read(clockProvider)(),
      );
      if (jpeg.path != picked.path) unawaited(_deleteTemp(file));
      if (!ref.mounted) return;
      if (photo == null) {
        ref.invalidateSelf();
        return;
      }
      _edit(WalkField.photo, (i) => i.copyWith(photo: photo));
      _set((s) => s.copyWith(photoFile: _store.photoFile(s.item, photo)));
    } on ImageCompressException {
      _set((s) => s.copyWith(photoFailed: true));
    } on FileSystemException {
      _set((s) => s.copyWith(photoFailed: true));
    } finally {
      _set((s) => s.copyWith(photoBusy: false));
      keep.close();
    }
  }

  static Future<void> _deleteTemp(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      // The system clears its temporary files.
    }
  }

  /// Writes what is not on the disk yet and answers the walk as it is sent.
  /// Null when it may not be sent, or no longer waits for the user.
  Future<WalkItem?> prepare() async {
    final s = state.value;
    if (s == null || !s.canSend) return null;
    final item = s.isNew
        ? s.item.copyWith(
            name: s.item.name!.trim(),
            description: s.item.description?.trim(),
          )
        : s.item;
    _dirty = item;
    final kept = await _flush(_store);
    if (kept) return item;
    if (ref.mounted) ref.invalidateSelf();
    return null;
  }

  void _set(WalkReviewState Function(WalkReviewState s) change) {
    if (!ref.mounted) return;
    final s = state.value;
    if (s != null) state = AsyncData(change(s));
  }

  /// Changes the walk and keeps it soon. What the server said about [field]
  /// no longer holds.
  void _edit(WalkField? field, WalkItem Function(WalkItem item) change) {
    if (!ref.mounted) return;
    _set((s) {
      final blamed = walkErrorField(s.item.lastError);
      final item = change(s.item)
          .copyWith(clearLastError: field != null && field == blamed);
      _dirty = item;
      return s.copyWith(item: item);
    });
    _save?.cancel();
    _save = Timer(_saveAfter, () => unawaited(_flush(_store)));
  }

  /// False when the walk no longer waits for the user.
  Future<bool> _flush(WalkQueueStore store) async {
    _save?.cancel();
    final item = _dirty;
    _dirty = null;
    if (item == null) return true;
    try {
      return await store.saveDraft(item);
    } on FileSystemException {
      return true; // A full disk must not keep the user from sending.
    }
  }
}
