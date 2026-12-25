// lib/features/create_post/post_composer.dart
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/album/album_providers.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/content/content_providers.dart';
import 'package:photobooking/data/content/post_publisher.dart';
import 'package:photobooking/data/content/post_summary.dart';
import 'package:photobooking/data/content/service_summary.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_providers.dart';
import 'package:photobooking/data/location/location_repository.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/media/upload_rejected.dart';
import 'package:photobooking/data/spots/spot.dart';
import 'package:photobooking/data/spots/spot_providers.dart';
import 'package:photobooking/data/spots/spot_rules.dart';
import 'package:photobooking/features/create_post/create_post_providers.dart';
import 'package:photobooking/features/explore/location_controller.dart';
import 'package:photobooking/features/settings/theme_mode_controller.dart';

enum ComposerImageStatus {
  local,
  uploading,
  uploaded,
  failed,

  /// The server refused the photo for good (contact details in it, or the
  /// account's uploads are suspended; be#84): the user removes it.
  blocked,
}

@immutable
class ComposerImage {
  const ComposerImage({
    required this.key,
    required this.picked,
    this.status = ComposerImageStatus.local,
    this.progress = 0,
    this.media,
    this.rejection,
  });

  /// Stable id inside the form; also the file name in Storage.
  final String key;
  final PickedImage picked;
  final ComposerImageStatus status;
  final double progress;
  final UploadedMedia? media;

  /// Why the photo is [ComposerImageStatus.blocked].
  final UploadRejected? rejection;

  ComposerImage copyWith({
    ComposerImageStatus? status,
    double? progress,
    UploadedMedia? media,
    UploadRejected? rejection,
  }) => ComposerImage(
    key: key,
    picked: picked,
    status: status ?? this.status,
    progress: progress ?? this.progress,
    media: media ?? this.media,
    rejection: rejection ?? this.rejection,
  );
}

@immutable
class ComposerState {
  const ComposerState({
    required this.draftId,
    this.images = const [],
    this.caption = '',
    this.serviceId,
    this.specialtyId,
    this.locationName,
    this.styleId,
    this.albumId,
    this.spotOffId,
    this.publishing = false,
    this.contactLeakField,
  });

  /// The id the post will have (a ULID), fixed for the life of the form so a
  /// retried publish overwrites instead of duplicating.
  final String draftId;
  final List<ComposerImage> images;
  final String caption;
  final String? serviceId;
  final String? specialtyId;
  final String? locationName;
  final String? styleId;

  /// The album the post is filed in; null = "Không xếp album". It may name an
  /// album that was deleted since; the screen and [PostComposerController.publish]
  /// check it against the user's albums.
  final String? albumId;

  /// The spot whose "Gắn với {tên điểm}" chip the user removed (S10.01); the
  /// chip stays off while that spot is the suggestion.
  final String? spotOffId;
  final bool publishing;

  /// The field the server refused for a phone number, e-mail or link
  /// (`caption` or `locationName`, be#153); the screen shows the error under
  /// it until that field is edited. The typed text is kept.
  final String? contactLeakField;

  /// A photo the server refused: "Đăng" waits until it is removed.
  bool get hasBlockedImage =>
      images.any((i) => i.status == ComposerImageStatus.blocked);

  /// The refusal to explain above the photo grid (the first blocked photo's).
  UploadRejected? get rejection => images
      .where((i) => i.status == ComposerImageStatus.blocked)
      .map((i) => i.rejection)
      .firstOrNull;

  bool get canPublish =>
      images.isNotEmpty &&
      serviceId != null &&
      !publishing &&
      !images.any((i) => i.status == ComposerImageStatus.uploading) &&
      !hasBlockedImage &&
      caption.length <= PostComposerController.maxCaption;

  ComposerState copyWith({
    List<ComposerImage>? images,
    String? caption,
    bool? publishing,
    String? contactLeakField,
    bool clearContactLeak = false,
  }) => ComposerState(
    draftId: draftId,
    images: images ?? this.images,
    caption: caption ?? this.caption,
    serviceId: serviceId,
    specialtyId: specialtyId,
    locationName: locationName,
    styleId: styleId,
    albumId: albumId,
    spotOffId: spotOffId,
    publishing: publishing ?? this.publishing,
    contactLeakField: clearContactLeak
        ? null
        : contactLeakField ?? this.contactLeakField,
  );

  ComposerState withService(String? id, String? specialty) => ComposerState(
    draftId: draftId,
    images: images,
    caption: caption,
    serviceId: id,
    specialtyId: specialty,
    locationName: locationName,
    styleId: styleId,
    albumId: albumId,
    spotOffId: spotOffId,
    publishing: publishing,
    contactLeakField: contactLeakField,
  );

  ComposerState withLocation(String? v) => ComposerState(
    draftId: draftId,
    images: images,
    caption: caption,
    serviceId: serviceId,
    specialtyId: specialtyId,
    locationName: v,
    styleId: styleId,
    albumId: albumId,
    spotOffId: spotOffId,
    publishing: publishing,
    // Editing the location clears its contact error (be#153).
    contactLeakField: contactLeakField == 'locationName'
        ? null
        : contactLeakField,
  );

  ComposerState withStyle(String? v) => ComposerState(
    draftId: draftId,
    images: images,
    caption: caption,
    serviceId: serviceId,
    specialtyId: specialtyId,
    locationName: locationName,
    styleId: v,
    albumId: albumId,
    spotOffId: spotOffId,
    publishing: publishing,
    contactLeakField: contactLeakField,
  );
}

extension on ComposerState {
  ComposerState withSpotOff(String? id) => ComposerState(
    draftId: draftId,
    images: images,
    caption: caption,
    serviceId: serviceId,
    specialtyId: specialtyId,
    locationName: locationName,
    styleId: styleId,
    albumId: albumId,
    spotOffId: id,
    publishing: publishing,
    contactLeakField: contactLeakField,
  );

  ComposerState withAlbum(String? id) => ComposerState(
    draftId: draftId,
    images: images,
    caption: caption,
    serviceId: serviceId,
    specialtyId: specialtyId,
    locationName: locationName,
    styleId: styleId,
    albumId: id,
    spotOffId: spotOffId,
    publishing: publishing,
    contactLeakField: contactLeakField,
  );
}

enum PublishOutcome {
  published,
  imageFailed,
  publishFailed,
  notReady,

  /// The caption or location holds a phone number, e-mail or link (be#153):
  /// nothing was posted; [ComposerState.contactLeakField] names the field.
  contactLeak,
}

@immutable
class PostPublishResult {
  const PostPublishResult(this.outcome, [this.postId]);
  final PublishOutcome outcome;
  final String? postId;
}

class PostComposerController extends Notifier<ComposerState> {
  static const maxImages = 10;
  static const maxCaption = 2000;

  final _busy = <String>{};

  /// The user this form belongs to, and a counter that changes whenever the
  /// form is rebuilt (sign-out, account switch). Work that started before a
  /// rebuild must not touch the new form.
  String? _owner;
  int _gen = 0;

  /// True once a publish of the current draftId failed at the publisher: its
  /// Firestore write may still be queued and land later, so the photos it
  /// points at must not be deleted from Storage.
  bool _publishAttempted = false;

  String? get _uid => ref.read(authRepositoryProvider).currentUser?.uid;

  /// The signed-in user, but only while the form still belongs to them.
  String? get _activeUid {
    final uid = _uid;
    return uid != null && uid == _owner ? uid : null;
  }

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);
  String _draftKey(String uid) => 'postDraft:$uid';

  @override
  ComposerState build() {
    final uid = _uid;
    _owner = uid;
    _gen++;
    _publishAttempted = false;
    _busy.clear();
    ref.listen(authStateProvider, (_, next) {
      final now = next.value?.uid;
      if (!next.isLoading && now != _owner) {
        ref.invalidateSelf();
      }
    });
    return (uid == null ? null : _restore(uid)) ??
        ComposerState(
          draftId: newUlid(),
          albumId: uid == null ? null : _prefs.getString(lastAlbumKey(uid)),
        );
  }

  ComposerState? _restore(String uid) {
    final raw = _prefs.getString(_draftKey(uid));
    if (raw == null) {
      return null;
    }
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return ComposerState(
        draftId: newUlid(),
        caption: (m['caption'] as String?) ?? '',
        serviceId: m['serviceId'] as String?,
        specialtyId: m['specialtyId'] as String?,
        locationName: m['locationName'] as String?,
        styleId: m['styleId'] as String?,
        // A stored null is an explicit "Không xếp album"; no key = never set.
        albumId: m.containsKey('albumId')
            ? m['albumId'] as String?
            : _prefs.getString(lastAlbumKey(uid)),
      );
    } catch (_) {
      return null;
    }
  }

  /// Text fields only: the picker's temporary photo files may be gone by the
  /// next session, so photos are not part of the draft.
  void _persist() {
    final uid = _activeUid;
    if (uid == null) {
      return;
    }
    final s = state;
    final empty =
        s.caption.isEmpty &&
        s.serviceId == null &&
        s.locationName == null &&
        s.styleId == null &&
        s.albumId == null;
    if (empty) {
      unawaited(_prefs.remove(_draftKey(uid)));
      return;
    }
    unawaited(
      _prefs.setString(
        _draftKey(uid),
        jsonEncode({
          'caption': s.caption,
          'serviceId': s.serviceId,
          'specialtyId': s.specialtyId,
          'locationName': s.locationName,
          'styleId': s.styleId,
          'albumId': s.albumId,
        }),
      ),
    );
  }

  Future<void> pickImages() async {
    final room = maxImages - state.images.length;
    if (room <= 0 || state.publishing) {
      return;
    }
    final gen = _gen;
    final picked = await ref.read(imagePickerProvider).pickImages(max: room);
    if (!ref.mounted || gen != _gen || picked.isEmpty || state.publishing) {
      return;
    }
    final left = maxImages - state.images.length;
    if (left <= 0) {
      return;
    }
    state = state.copyWith(
      images: [
        ...state.images,
        for (final p in picked.take(left))
          ComposerImage(key: newUlid(), picked: p),
      ],
    );
  }

  void removeImage(String key) {
    if (state.publishing) {
      return;
    }
    final i = state.images.indexWhere((e) => e.key == key);
    if (i < 0 || state.images[i].status == ComposerImageStatus.uploading) {
      return;
    }
    final media = state.images[i].media;
    state = state.copyWith(images: [...state.images]..removeAt(i));
    if (media != null && !_publishAttempted) {
      unawaited(_deleteQuietly(media.storagePath));
    }
  }

  Future<void> _deleteQuietly(String path) async {
    try {
      await ref.read(mediaUploaderProvider).delete(path);
    } catch (_) {
      // An object we could not delete stays behind; nothing else depends on it.
    }
  }

  void moveImage(String key, int delta) {
    if (state.publishing) {
      return;
    }
    final list = [...state.images];
    final from = list.indexWhere((e) => e.key == key);
    final to = from + delta;
    if (from < 0 || to < 0 || to >= list.length) {
      return;
    }
    list.insert(to, list.removeAt(from));
    state = state.copyWith(images: list);
  }

  void setCaption(String v) {
    if (state.publishing) {
      return;
    }
    state = state.copyWith(
      caption: v,
      clearContactLeak: state.contactLeakField == 'caption',
    );
    _persist();
  }

  void setService(ServiceSummary? s) {
    if (state.publishing) {
      return;
    }
    state = state.withService(s?.id, s?.specialtyId);
    _persist();
  }

  void setLocation(String? v) {
    if (state.publishing) {
      return;
    }
    final t = v?.trim();
    state = state.withLocation(t == null || t.isEmpty ? null : t);
    _persist();
  }

  void setStyle(String? id) {
    if (state.publishing) {
      return;
    }
    state = state.withStyle(id);
    _persist();
  }

  /// What the S10.01 chip shows now; the post is tagged with it on publish.
  SpotEntry? _suggestedSpot() => spotSuggestionFor(
    state,
    spots: ref.read(spotDirectoryProvider).value,
    device: ref.read(locationControllerProvider).location,
  );

  /// "×" on the "Gắn với {tên điểm}" chip: the post is not tagged.
  void dismissSpot(String spotId) {
    if (state.publishing) {
      return;
    }
    state = state.withSpotOff(spotId);
  }

  void setAlbum(String? albumId) {
    if (state.publishing) {
      return;
    }
    state = state.withAlbum(albumId);
    _persist();
  }

  /// The album to send: the chosen one only while it still exists (a deleted
  /// last-used album must not reach the server). When the albums cannot be
  /// read the choice is sent as is; the server detaches a missing album.
  Future<String?> _liveAlbum(String? id) async {
    if (id == null) {
      return null;
    }
    // Hold the autoDispose provider open while waiting, and wait for the
    // sign-in state so a not-yet-resolved user does not read as "no albums".
    final hold = ref.listen(myAlbumsProvider, (_, _) {});
    try {
      await ref.read(authStateProvider.future);
      final mine = await ref.read(myAlbumsProvider.future);
      return mine.any((a) => a.id == id) ? id : null;
    } catch (_) {
      return id;
    } finally {
      hold.close();
    }
  }

  ComposerImage? _image(String key) {
    for (final i in state.images) {
      if (i.key == key) {
        return i;
      }
    }
    return null;
  }

  void _update(String key, ComposerImage Function(ComposerImage) f) {
    if (!ref.mounted) {
      return;
    }
    state = state.copyWith(
      images: [for (final i in state.images) i.key == key ? f(i) : i],
    );
  }

  Future<bool> _upload(String key, String uid) async {
    final img = _image(key);
    if (img == null) {
      return false;
    }
    _update(
      key,
      (i) => i.copyWith(status: ComposerImageStatus.uploading, progress: 0),
    );
    final gen = _gen;
    final path = 'posts/$uid/${state.draftId}/$key.jpg';
    try {
      await for (final e
          in ref
              .read(mediaUploaderProvider)
              .upload(
                img.picked,
                storagePath: path,
                purpose: ImagePurpose.portfolio,
              )) {
        final media = e.media;
        if (media != null) {
          if (gen != _gen || !ref.mounted || _image(key) == null) {
            // The photo was dropped (or the user changed) while it uploaded.
            unawaited(_deleteQuietly(media.storagePath));
            return false;
          }
          _update(
            key,
            (i) => i.copyWith(
              status: ComposerImageStatus.uploaded,
              progress: 1,
              media: media,
            ),
          );
        } else {
          _update(key, (i) => i.copyWith(progress: e.fraction));
        }
      }
      return _image(key)?.status == ComposerImageStatus.uploaded;
    } catch (e) {
      final rejected = e is UploadRejected ? e : null;
      _update(
        key,
        (i) => rejected == null
            ? i.copyWith(status: ComposerImageStatus.failed)
            : i.copyWith(
                status: ComposerImageStatus.blocked,
                rejection: rejected,
              ),
      );
      return false;
    }
  }

  /// Uploads one photo again (the "thử lại" on a failed tile).
  Future<void> retryImage(String key) async {
    final uid = _activeUid;
    final img = _image(key);
    if (uid == null ||
        img == null ||
        img.status != ComposerImageStatus.failed ||
        state.publishing ||
        !_busy.add(key)) {
      return;
    }
    try {
      await _upload(key, uid);
    } finally {
      _busy.remove(key);
    }
  }

  Future<PostPublishResult> publish() async {
    final uid = _activeUid;
    if (uid == null || !state.canPublish) {
      return const PostPublishResult(PublishOutcome.notReady);
    }
    final gen = _gen;
    final prefs = _prefs;
    final publisher = ref.read(postPublisherProvider);
    state = state.copyWith(publishing: true, clearContactLeak: true);
    for (final key in [for (final i in state.images) i.key]) {
      final img = _image(key);
      if (img == null || img.status == ComposerImageStatus.uploaded) {
        continue;
      }
      if (!await _upload(key, uid)) {
        if (ref.mounted && gen == _gen) {
          state = state.copyWith(publishing: false);
        }
        return const PostPublishResult(PublishOutcome.imageFailed);
      }
    }
    if (!ref.mounted || gen != _gen) {
      return const PostPublishResult(PublishOutcome.notReady);
    }
    final albumId = await _liveAlbum(state.albumId);
    if (!ref.mounted || gen != _gen) {
      return const PostPublishResult(PublishOutcome.notReady);
    }
    final s = state;
    final spotId = _suggestedSpot()?.spotId;
    try {
      final post = await publisher.publish(
        PostDraft(
          id: s.draftId,
          photographerId: uid,
          serviceId: s.serviceId!,
          specialtyId: s.specialtyId,
          images: [
            for (final i in s.images)
              PostImage(
                url: i.media!.url,
                width: i.media!.width,
                height: i.media!.height,
                fileId: i.media!.fileId,
              ),
          ],
          caption: s.caption.trim(),
          locationName: s.locationName,
          styleId: s.styleId,
          albumId: albumId,
          spotId: spotId,
        ),
      );
      if (ref.mounted) {
        ref.read(ownPostsChangedProvider.notifier).bump();
      }
      await prefs.remove(_draftKey(uid));
      if (albumId != null) {
        await prefs.setString(lastAlbumKey(uid), albumId);
        if (ref.mounted) {
          ref.invalidate(lastAlbumProvider);
        }
      }
      if (ref.mounted && gen == _gen) {
        _publishAttempted = false;
        state = ComposerState(draftId: newUlid(), albumId: albumId);
      }
      return PostPublishResult(PublishOutcome.published, post.id);
    } catch (e) {
      if (e is PostPublishError && e.code == 'contact_leak') {
        // Refused before anything was written: keep the text, the photos and
        // the spot tag; the screen shows the error under the field.
        if (ref.mounted && gen == _gen) {
          state = state.copyWith(
            publishing: false,
            contactLeakField: e.field ?? 'caption',
          );
        }
        return const PostPublishResult(PublishOutcome.contactLeak);
      }
      if (ref.mounted && gen == _gen) {
        _publishAttempted = true;
        state = state.copyWith(publishing: false);
        // The rules refuse a tag whose spot was archived meanwhile, and the
        // app cannot tell that from a network failure: drop the tag (the chip
        // goes away) so the retry publishes the post without it.
        if (spotId != null) {
          state = state.withSpotOff(spotId);
        }
      }
      return const PostPublishResult(PublishOutcome.publishFailed);
    }
  }
}

/// Kept while the app runs, so the form survives switching tabs.
final postComposerProvider =
    NotifierProvider<PostComposerController, ComposerState>(
      PostComposerController.new,
    );

/// The spot S10.01 suggests for the post being written (the "Gắn với {tên
/// điểm} ×" chip), or null: no location text, none fits, the directory is not
/// there yet, or the user removed it.
SpotEntry? spotSuggestionFor(
  ComposerState s, {
  required List<SpotEntry>? spots,
  required ApproxLocation? device,
}) {
  final text = s.locationName;
  if (text == null || spots == null) {
    return null;
  }
  final spot = suggestSpotForPost(
    locationText: text,
    lat: device?.lat,
    lng: device?.lng,
    spots: spots,
  );
  return spot == null || spot.spotId == s.spotOffId ? null : spot;
}

/// [spotSuggestionFor] for the screen; rebuilds when the text, the removal,
/// the directory or the device position change.
final postSpotSuggestionProvider = Provider.autoDispose<SpotEntry?>((ref) {
  final s = ref.watch(postComposerProvider);
  return spotSuggestionFor(
    s,
    spots: ref.watch(spotDirectoryProvider).value,
    device: ref.watch(locationControllerProvider.select((l) => l.location)),
  );
});
