// lib/data/organizer/http_organizer_repository.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/booking/booking_topics.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/list_report.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/media/image_picker_port.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/media_uploader.dart';
import 'package:photobooking/data/organizer/organizer.dart';
import 'package:photobooking/data/organizer/organizer_repository.dart';

/// `OrganizerRepository` over the booking-be API (#54). Images go through the
/// file store (#50): the avatar and each claim proof are uploaded first
/// ([uploader], purposes `avatar` and `claim_proof`) and the request names the
/// uploaded file by id (`avatarFileId`, `proofFileIds`). [uid] is the
/// signed-in user (null while signed out: own-data streams are empty).
class HttpOrganizerRepository implements OrganizerRepository {
  HttpOrganizerRepository(
    this._api, {
    required this.uid,
    required this.uploader,
    this.channel,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());
  final ApiClient _api;
  final String? uid;
  final MediaUploader uploader;
  final DateTime Function() _clock;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  static bool _validId(String id) => id.isNotEmpty && !id.contains('/');

  Future<T> _guard<T>(Future<T> Function() run) async {
    try {
      return await run();
    } on ApiException catch (e) {
      throw OrganizerError(
        switch (e.code) {
          ApiException.malformed => 'invalid_response',
          final code => code,
        },
        field: e.field,
      );
    }
  }

  static Map<String, dynamic> _object(Object? json) =>
      json is Map<String, dynamic>
      ? json
      : throw const ApiException(200, ApiException.malformed);

  String _today() => vnDateKey(_clock());

  Future<T?> _orNull<T>(Future<T> Function() read) async {
    try {
      return await read();
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  // ---- reads ----------------------------------------------------------------

  @override
  Stream<Organizer?> watchMine() {
    final me = uid;
    if (me == null) return Stream.value(null);
    return watchQuery(
      topics: [BookingTopics.organizerPrivate(me)],
      channel: channel,
      fetch: () => _guard(
        () async => _orNull(
          () async => organizerFromJson(await _api.get(ApiPaths.myOrganizer)),
        ),
      ),
    );
  }

  @override
  Stream<Organizer?> watch(String uid) {
    if (!_validId(uid)) return Stream.value(null);
    return watchQuery(
      topics: [BookingTopics.organizerPublic(uid)],
      channel: channel,
      fetch: () => _guard(
        () async => _orNull(
          () async =>
              organizerPublicFromJson(await _api.get(ApiPaths.organizer(uid))),
        ),
      ),
    );
  }

  @override
  Stream<List<SpotClaim>> watchMyClaims() {
    final me = uid;
    if (me == null) return Stream.value(const []);
    return watchQuery(
      topics: [BookingTopics.spotClaims(me)],
      channel: channel,
      fetch: () => _guard(() async {
        final json = _object(
          await _api.get(ApiPaths.spotClaims, query: {'mine': '1'}),
        );
        return listReported(
          json['items'],
          spotClaimFromJson,
          list: 'spot claims',
        )..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }),
    );
  }

  @override
  Stream<List<GateStaff>> watchGateStaff() {
    final me = uid;
    if (me == null) return Stream.value(const []);
    return watchQuery(
      topics: [BookingTopics.gateStaff(me)],
      channel: channel,
      fetch: () => _guard(() async {
        final today = _today();
        final json = _object(await _api.get(ApiPaths.gateStaff));
        return [
          for (final g in listReported(
            json['items'],
            (i) => gateStaffFromJson(i, me, today),
            list: 'gate staff',
          ))
            if (g.status != GateStaffStatus.removed) g,
        ]..sort((a, b) => b.invitedAt.compareTo(a.invitedAt));
      }),
    );
  }

  /// Only the invites still open: the API lists no other rows naming the
  /// caller as gate staff.
  @override
  Stream<List<GateStaff>> watchMyGateInvites() {
    final me = uid;
    if (me == null) return Stream.value(const []);
    return watchQuery(
      topics: [BookingTopics.gateInvites(me)],
      channel: channel,
      fetch: () => _guard(() async {
        final json = _object(await _api.get(ApiPaths.gateInvites));
        return listReported(
          json['items'],
          (i) => gateInviteFromJson(i, me),
          list: 'gate invites',
        )..sort((a, b) => b.invitedAt.compareTo(a.invitedAt));
      }),
    );
  }

  @override
  Stream<EntryDay?> watchEntryDay(String eventId, String day) {
    if (!_validId(eventId) || !_validId(day)) return Stream.value(null);
    return watchQuery(
      topics: [BookingTopics.entryDay(eventId, day)],
      channel: channel,
      fetch: () => _guard(
        () async => _orNull(
          () async =>
              entryDayFromJson(await _api.get(ApiPaths.entryDay(eventId, day))),
        ),
      ),
    );
  }

  // ---- writes ---------------------------------------------------------------

  /// Uploads [image] and returns the id of the file ([UploadedMedia.fileId],
  /// the path when the uploader names none). A failed upload is `network`.
  Future<String> _upload(PickedImage image, ImagePurpose purpose) async {
    UploadedMedia? done;
    try {
      await for (final e in uploader.upload(
        image,
        storagePath: '${purpose.code}/${newUlid()}',
        purpose: purpose,
      )) {
        if (e.isDone) done = e.media;
      }
    } on ApiException {
      rethrow;
    } on Object {
      throw const OrganizerError('network');
    }
    if (done == null) throw const OrganizerError('network');
    return done.fileId ?? done.storagePath;
  }

  @override
  Future<Organizer?> becomeOrganizer({
    required String name,
    required String bio,
    PickedImage? avatar,
  }) async {
    final fileId = avatar == null
        ? null
        : await _guard(() => _upload(avatar, ImagePurpose.avatar));
    return _guard(
      () async => organizerFromJson(
        await _api.put(
          ApiPaths.myOrganizer,
          becomeOrganizerBody(name, bio, fileId),
        ),
      ),
    );
  }

  @override
  Future<String> claimSpot({
    String? spotId,
    SpotProposal? proposal,
    required List<PickedImage> proofs,
    String? note,
  }) => _guard(() async {
    final ids = <String>[];
    for (final p in proofs) {
      ids.add(await _upload(p, ImagePurpose.claimProof));
    }
    final res = _object(
      await _api.post(
        ApiPaths.spotClaims,
        claimSpotBody(
          spotId: spotId,
          proposal: proposal,
          fileIds: ids,
          note: note,
        ),
        idempotencyKey: newUlid(),
      ),
    );
    final id = res['claimId'];
    if (id is! String) throw const ApiException(200, ApiException.malformed);
    return id;
  });

  /// The API has no `cover` on `updateManagedSpot` (no file-id cover yet): a
  /// [cover] is not uploaded and the spot keeps its cover; the other fields
  /// are sent.
  @override
  Future<void> updateManagedSpot(
    String spotId, {
    String? description,
    List<String>? tips,
    PickedImage? cover,
    OpenHours? openHours,
    SpotAccess? access,
    bool clearAccess = false,
  }) => _guard(
    () => _api.patch(
      ApiPaths.spotManaged(spotId),
      managedSpotBody(
        description: description,
        tips: tips,
        openHours: openHours,
        access: access,
        clearAccess: clearAccess,
      ),
    ),
  );

  @override
  Future<void> saveResident(String spotId, Resident resident) => _guard(
    () => _api.put(
      ApiPaths.spotResident(spotId, resident.providerId),
      residentBody(resident),
    ),
  );

  @override
  Future<void> removeResident(String spotId, String providerId) =>
      _guard(() => _api.delete(ApiPaths.spotResident(spotId, providerId)));

  @override
  Future<void> inviteGateStaff(String target) => _guard(
    () => _api.post(ApiPaths.gateStaff, {
      'target': target,
    }, idempotencyKey: newUlid()),
  );

  @override
  Future<void> respondGateStaff(String organizerId, {required bool accept}) =>
      _guard(
        () => _api.post(ApiPaths.gateStaffRespond(organizerId), {
          'accept': accept,
        }),
      );

  @override
  Future<void> removeGateStaff(String staffUid) =>
      _guard(() => _api.delete(ApiPaths.gateStaffMember(staffUid)));

  @override
  Future<({int refunded, int left})> closeEntryDay(
    String eventId,
    String day,
  ) => _guard(() async {
    final res = _object(
      await _api.post(
        ApiPaths.entryDayClose(eventId, day),
        const {},
        idempotencyKey: newUlid(),
      ),
    );
    final refunded = res['refunded'];
    final left = res['left'];
    if (refunded is! int || left is! int) {
      throw const ApiException(200, ApiException.malformed);
    }
    return (refunded: refunded, left: left);
  });
}
