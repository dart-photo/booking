// test/support/fake_viewpoints_repository.dart
import 'dart:async';
import 'dart:io';

import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

/// Public viewpoints for widget tests: [spots] answers [watchSpot]; [push]
/// emits a new value to every open listener.
class FakeViewpointsRepository implements ViewpointsRepository {
  final Map<String, SpotViewpoints?> spots = {};
  int watchCalls = 0;
  final _live = <String, List<StreamController<SpotViewpoints?>>>{};

  @override
  Stream<SpotViewpoints?> watchSpot(String spotId) {
    watchCalls++;
    late StreamController<SpotViewpoints?> c;
    c = StreamController<SpotViewpoints?>(
      onListen: () {
        (_live[spotId] ??= []).add(c);
        c.add(spots[spotId]);
      },
      onCancel: () => _live[spotId]?.remove(c),
    );
    return c.stream;
  }

  /// What [spotAt] answers.
  String? spotHere;

  @override
  Future<String?> spotAt(MapPoint at) async => spotHere;

  void push(String spotId, SpotViewpoints? v) {
    spots[spotId] = v;
    for (final c in List.of(_live[spotId] ?? const [])) {
      c.add(v);
    }
  }
}

/// An in-memory server for the collector with the be#77, be#81 and be#83
/// rules: rows by id, both sort directions, R5 dedup by `(uid, clientId)`,
/// `version` checks, `reviewableByMe` and `same_person` from [otherAdmins],
/// photos `not_ready` (422) until [readyAfter]. A PATCH follows the real one:
/// an absent key keeps the stored value, an explicit null clears it; a
/// creator's edit moves the row back to draft and clears `rejectReason`, a
/// reviewer's keeps the status, and a creator's body carrying `pinnedRank` is
/// 403 `permission_denied` (R81.6). Files: `POST /v1/files` replays the stored
/// ticket for a known idempotency key; the store answers 403 once a ticket is
/// older than [presignTtl] (or the next of [storeStatuses]); `complete` is 422
/// `not_ready` until the object is in the store. [requests] logs the wire body
/// and `Idempotency-Key` of every write.
class FakeStaffViewpointsRepository implements StaffViewpointsRepository {
  FakeStaffViewpointsRepository({
    this.myRole = const MyStaffRole(
      role: 'creator',
      mfaEnrolled: true,
      stepUpRequired: false,
    ),
    this.uid = 'u-me',
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  MyStaffRole myRole;

  /// The caller.
  String uid;

  /// Admins other than the caller; zero lets an admin review their own row.
  int otherAdmins = 1;

  /// Rows by id (insertion order is creation order).
  final Map<String, StaffViewpoint> rows = {};
  List<StaffMember> team = const [];
  List<StaffSpotHit> spotHits = const [];
  final Map<String, SpotLayout> layouts = {};

  /// A photo is `not_ready` (the file stays `processing`) until this instant.
  DateTime? readyAfter;

  /// Elevation answer per point; null when the source is down.
  double? Function(MapPoint p) elevationOf = (_) => 6;

  final DateTime Function() _now;
  final List<String> calls = [];
  final Set<String> filesCompleted = {};
  int createCount = 0;
  int _seq = 0;
  final Map<String, String> _byClient = {};
  final Map<String, ({ApiException error, bool afterCommit})> _failNext = {};

  /// Every write as the HTTP adapter would send it.
  final List<({String call, Map<String, Object?>? body, String? key})>
  requests = [];

  /// Idempotency keys of `POST /v1/files`, in call order.
  final List<String> fileKeys = [];

  /// File ids of every store POST that answered 2xx, in call order.
  final List<String> storePosts = [];

  /// The next store answers, before the expiry check.
  final List<int> storeStatuses = [];
  Duration presignTtl = const Duration(seconds: 600);
  final Map<String, ({String fileId, DateTime issuedAt})> _tickets = {};
  final Set<String> _inStore = {};

  /// Files whose processing fails (`complete` answers `failed`).
  final Set<String> failingFiles = {};

  /// The next call of [op] (the method name, e.g. `create`) throws [e]; with
  /// [afterCommit] the effect is applied first (a lost response).
  void failNext(String op, ApiException e, {bool afterCommit = false}) =>
      _failNext[op] = (error: e, afterCommit: afterCommit);

  void _begin(String op, String call) {
    calls.add(call);
    final f = _failNext[op];
    if (f != null && !f.afterCommit) {
      _failNext.remove(op);
      throw f.error;
    }
  }

  T _end<T>(String op, T value) {
    final f = _failNext[op];
    if (f != null && f.afterCommit) {
      _failNext.remove(op);
      throw f.error;
    }
    return value;
  }

  bool get _isAdmin => myRole.collectorRole == CollectorRole.admin;

  /// What the caller sees: the stored row with `reviewableByMe`; looking at a
  /// row does not touch it.
  StaffViewpoint _view(StaffViewpoint r) => _copy(
    r,
    reviewableByMe: _isAdmin && !(r.createdBy == uid && otherAdmins > 0),
    touch: false,
  );

  StaffViewpoint _copy(
    StaffViewpoint r, {
    ViewpointStatus? status,
    int? version,
    String? rejectReason,
    bool clearRejectReason = false,
    String? reviewedBy,
    DateTime? reviewedAt,
    List<StaffPhoto>? photos,
    bool? reviewableByMe,
    bool touch = true,
  }) => StaffViewpoint(
    id: r.id,
    spotId: r.spotId,
    name: r.name,
    shortName: r.shortName,
    pinnedRank: r.pinnedRank,
    description: r.description,
    point: r.point,
    accuracyM: r.accuracyM,
    elevationM: r.elevationM,
    groundElevationM: r.groundElevationM,
    floorCode: r.floorCode,
    zoneId: r.zoneId,
    headingDeg: r.headingDeg,
    bestTimes: r.bestTimes,
    bestMonths: r.bestMonths,
    needsTicket: r.needsTicket,
    accessNote: r.accessNote,
    status: status ?? r.status,
    source: r.source,
    clientId: r.clientId,
    createdBy: r.createdBy,
    reviewedBy: reviewedBy ?? r.reviewedBy,
    reviewedAt: reviewedAt ?? r.reviewedAt,
    rejectReason: clearRejectReason ? null : rejectReason ?? r.rejectReason,
    capturedAt: r.capturedAt,
    version: version ?? r.version,
    createdAt: r.createdAt,
    updatedAt: touch ? _now().toUtc() : r.updatedAt,
    photos: photos ?? r.photos,
    reviewableByMe: reviewableByMe ?? r.reviewableByMe,
  );

  /// Applies the body the real adapter sends: absent keys keep, nulls clear.
  StaffViewpoint _patch(StaffViewpoint r, Map<String, Object?> body) {
    T? opt<T>(String k, T? current, T? Function(Object?) read) =>
        body.containsKey(k)
        ? (body[k] == null ? null : read(body[k]))
        : current;
    final point = body['point'];
    return StaffViewpoint(
      id: r.id,
      spotId: r.spotId,
      name: (body['name'] as String?) ?? r.name,
      shortName: r.shortName,
      pinnedRank: r.pinnedRank,
      description: opt<String>(
        'description',
        r.description,
        (v) => v as String,
      ),
      point: point is Map
          ? MapPoint(
              lat: (point['lat']! as num).toDouble(),
              lng: (point['lng']! as num).toDouble(),
            )
          : r.point,
      accuracyM: opt<double>(
        'accuracyM',
        r.accuracyM,
        (v) => (v! as num).toDouble(),
      ),
      elevationM: r.elevationM,
      groundElevationM: r.groundElevationM,
      floorCode: opt<String>('floorCode', r.floorCode, (v) => v as String),
      zoneId: opt<String>('zoneId', r.zoneId, (v) => v as String),
      headingDeg: opt<int>(
        'headingDeg',
        r.headingDeg,
        (v) => (v! as num).toInt(),
      ),
      bestTimes: body['bestTimes'] is List
          ? [
              for (final c in body['bestTimes']! as List)
                BestTime.values.firstWhere((t) => t.code == c),
            ]
          : r.bestTimes,
      bestMonths: body['bestMonths'] is List
          ? [for (final m in body['bestMonths']! as List) (m as num).toInt()]
          : r.bestMonths,
      needsTicket: (body['needsTicket'] as bool?) ?? r.needsTicket,
      accessNote: opt<String>('accessNote', r.accessNote, (v) => v as String),
      // A creator's edit puts the row back to draft and clears the reason
      // (R6); a reviewer's keeps the status.
      status: _isAdmin || r.status == ViewpointStatus.approved
          ? r.status
          : ViewpointStatus.draft,
      source: r.source,
      clientId: r.clientId,
      createdBy: r.createdBy,
      reviewedBy: r.reviewedBy,
      reviewedAt: r.reviewedAt,
      rejectReason: _isAdmin || r.status == ViewpointStatus.approved
          ? r.rejectReason
          : null,
      capturedAt: body['capturedAt'] is String
          ? DateTime.parse(body['capturedAt']! as String).toUtc()
          : r.capturedAt,
      version: r.version + 1,
      createdAt: r.createdAt,
      updatedAt: _now().toUtc(),
      photos: r.photos,
      reviewableByMe: r.reviewableByMe,
    );
  }

  List<StaffPhoto> _photos(List<PhotoRef> photos) => [
    for (var i = 0; i < photos.length; i++)
      StaffPhoto(
        fileId: photos[i].fileId,
        position: i,
        headingDeg: photos[i].headingDeg,
        capturedAt: photos[i].capturedAt,
        url: 'https://fake.test/${photos[i].fileId}.jpg',
        thumbUrl: 'https://fake.test/${photos[i].fileId}-t.jpg',
        expiresAt: _now().toUtc().add(const Duration(hours: 1)),
      ),
  ];

  StaffViewpoint _row(String id) =>
      rows[id] ?? (throw const ApiException(404, 'not_found'));

  /// Adds a row as the server would have it (for test set-up).
  void seed(StaffViewpoint v) => rows[v.id] = v;

  Iterable<StaffViewpoint> _visible() => rows.values.where(
    (r) =>
        _isAdmin || r.createdBy == uid || r.status == ViewpointStatus.approved,
  );

  ViewpointPage<StaffViewpoint> _page(
    Iterable<StaffViewpoint> all,
    ListSort sort,
    String? after,
    int limit,
  ) {
    final sorted = all.toList()
      ..sort(
        (a, b) => sort == ListSort.newest
            ? b.updatedAt.compareTo(a.updatedAt)
            : a.updatedAt.compareTo(b.updatedAt),
      );
    final start = after == null ? 0 : int.tryParse(after) ?? 0;
    final slice = sorted.skip(start).take(limit).toList();
    final more = start + slice.length < sorted.length;
    return ViewpointPage(
      items: [for (final r in slice) _view(r)],
      next: more ? '${start + slice.length}' : null,
    );
  }

  @override
  Future<MyStaffRole> myStaffRole() async {
    _begin('myStaffRole', 'GET /v1/me/staff-role');
    return _end('myStaffRole', myRole);
  }

  @override
  Future<List<StaffMember>> staffMembers() async {
    _begin('staffMembers', 'GET /v1/staff/members');
    return _end('staffMembers', team);
  }

  @override
  Future<List<StaffSpotHit>> searchSpots({String? q, MapPoint? near}) async {
    _begin('searchSpots', 'GET /v1/staff/spots/search');
    final hits = [
      for (final h in spotHits)
        if (q == null || h.name.toLowerCase().contains(q.toLowerCase())) h,
    ];
    return _end('searchSpots', hits);
  }

  @override
  Future<SpotLayout> layout(String spotId) async {
    _begin('layout', 'GET /v1/staff/spots/$spotId/layout');
    final l = layouts[spotId];
    if (l == null) throw const ApiException(404, 'not_found');
    return _end('layout', l);
  }

  @override
  Future<ViewpointPage<StaffViewpoint>> listSpot(
    String spotId, {
    ViewpointStatus? status,
    String? after,
    int limit = 50,
  }) async {
    _begin('listSpot', 'GET /v1/staff/spots/$spotId/viewpoints');
    final page = _page(
      _visible().where(
        (r) => r.spotId == spotId && (status == null || r.status == status),
      ),
      ListSort.newest,
      after,
      limit,
    );
    return _end('listSpot', page);
  }

  @override
  Future<ViewpointPage<StaffViewpoint>> list({
    ViewpointStatus? status,
    bool mine = false,
    ListSort sort = ListSort.newest,
    String? after,
    int limit = 20,
  }) async {
    _begin('list', 'GET /v1/staff/viewpoints');
    final page = _page(
      _visible().where(
        (r) =>
            (status == null || r.status == status) &&
            (!mine || r.createdBy == uid),
      ),
      sort,
      after,
      limit,
    );
    return _end('list', page);
  }

  @override
  Future<StaffViewpoint> create(
    String spotId,
    ViewpointFields fields,
    List<PhotoRef> photos, {
    required String clientId,
  }) async {
    _begin('create', 'POST /v1/staff/spots/$spotId/viewpoints');
    requests.add((
      call: 'POST /v1/staff/spots/$spotId/viewpoints',
      body: createViewpointBody(fields, photos, clientId: clientId),
      key: clientId,
    ));
    final key = '$uid/$clientId';
    final existing = _byClient[key];
    if (existing != null) return _end('create', _view(_row(existing)));
    createCount++;
    final id = 'vp_${++_seq}';
    final now = _now().toUtc();
    final row = StaffViewpoint(
      id: id,
      spotId: spotId,
      name: fields.name,
      description: fields.description,
      point: fields.point,
      accuracyM: fields.accuracyM?.toDouble(),
      floorCode: fields.floorCode,
      zoneId: fields.zoneId,
      headingDeg: fields.headingDeg,
      bestTimes: fields.bestTimes,
      bestMonths: fields.bestMonths,
      needsTicket: fields.needsTicket,
      accessNote: fields.accessNote,
      status: ViewpointStatus.draft,
      source: 'app',
      clientId: clientId,
      createdBy: uid,
      capturedAt: fields.capturedAt,
      version: 1,
      createdAt: now,
      updatedAt: now,
      photos: _photos(photos),
    );
    rows[id] = row;
    _byClient[key] = id;
    return _end('create', _view(row));
  }

  @override
  Future<StaffViewpoint> update(
    String id,
    ViewpointFields fields,
    List<PhotoRef> photos, {
    required int version,
  }) async {
    _begin('update', 'PATCH /v1/staff/viewpoints/$id');
    final body = updateViewpointBody(fields, photos, version: version);
    requests.add((
      call: 'PATCH /v1/staff/viewpoints/$id',
      body: body,
      key: null,
    ));
    final r = _row(id);
    if (body.containsKey('pinnedRank') && !_isAdmin) {
      throw const ApiException(403, 'permission_denied');
    }
    if (version != r.version) throw const ApiException(409, 'conflict');
    final next = _copy(_patch(r, body), photos: _photos(photos));
    rows[id] = next;
    return _end('update', _view(next));
  }

  @override
  Future<StaffViewpoint> submit(String id) async {
    _begin('submit', 'POST /v1/staff/viewpoints/$id/submit');
    final r = _row(id);
    if (r.status != ViewpointStatus.draft) {
      throw const ApiException(409, 'conflict');
    }
    final ready = readyAfter;
    if (ready != null && _now().isBefore(ready)) {
      throw const ApiException(422, 'not_ready');
    }
    final next = _copy(
      r,
      status: ViewpointStatus.submitted,
      version: r.version + 1,
    );
    rows[id] = next;
    return _end('submit', _view(next));
  }

  @override
  Future<StaffViewpoint> review(
    String id, {
    required bool approve,
    String? reason,
  }) async {
    _begin('review', 'POST /v1/staff/viewpoints/$id/review');
    final r = _row(id);
    if (!_isAdmin) throw const ApiException(403, 'permission_denied');
    if (r.status != ViewpointStatus.submitted) {
      throw const ApiException(409, 'conflict');
    }
    if (r.createdBy == uid && otherAdmins > 0) {
      throw const ApiException(409, 'same_person');
    }
    final ready = readyAfter;
    if (approve && ready != null && _now().isBefore(ready)) {
      throw const ApiException(422, 'not_ready');
    }
    final next = _copy(
      r,
      status: approve ? ViewpointStatus.approved : ViewpointStatus.rejected,
      version: r.version + 1,
      reviewedBy: uid,
      reviewedAt: _now().toUtc(),
      rejectReason: approve ? null : reason?.trim(),
      clearRejectReason: approve,
    );
    rows[id] = next;
    return _end('review', _view(next));
  }

  @override
  Future<List<double?>> elevation(List<MapPoint> points) async {
    _begin('elevation', 'GET /v1/staff/elevation');
    return _end('elevation', [for (final p in points) elevationOf(p)]);
  }

  @override
  Future<void> ensureProfile(AuthUser user) async {
    _begin('ensureProfile', 'PUT /v1/me');
    _end('ensureProfile', null);
  }

  @override
  Future<FileTicket> createPhotoFile({
    ImagePurpose purpose = ImagePurpose.viewpointPhoto,
    required int sizeBytes,
    required String idempotencyKey,
  }) async {
    _begin('createPhotoFile', 'POST /v1/files');
    fileKeys.add(idempotencyKey);
    requests.add((
      call: 'POST /v1/files',
      body: {'size': sizeBytes},
      key: idempotencyKey,
    ));
    final t = _tickets[idempotencyKey] ??= (
      fileId: 'file_$idempotencyKey',
      issuedAt: _now(),
    );
    return _end(
      'createPhotoFile',
      FileTicket(
        fileId: t.fileId,
        url: Uri.parse('https://store.fake/up'),
        fields: {'key': t.fileId},
      ),
    );
  }

  @override
  Future<int> postToStore(FileTicket ticket, File jpeg) async {
    _begin('postToStore', 'POST ${ticket.url}');
    await jpeg.length();
    final issued = _tickets.values
        .where((t) => t.fileId == ticket.fileId)
        .firstOrNull
        ?.issuedAt;
    final status = storeStatuses.isNotEmpty
        ? storeStatuses.removeAt(0)
        : issued == null || _now().difference(issued) > presignTtl
        ? 403
        : 204;
    if (status ~/ 100 == 2) {
      _inStore.add(ticket.fileId);
      storePosts.add(ticket.fileId);
    }
    return _end('postToStore', status);
  }

  @override
  Future<FileState> completeFile(String fileId) async {
    _begin('completeFile', 'POST /v1/files/$fileId/complete');
    if (!_inStore.contains(fileId)) {
      throw const ApiException(422, 'not_ready');
    }
    filesCompleted.add(fileId);
    if (failingFiles.contains(fileId)) {
      return _end('completeFile', FileState.failed);
    }
    final ready = readyAfter;
    return _end(
      'completeFile',
      ready != null && _now().isBefore(ready)
          ? FileState.processing
          : FileState.ready,
    );
  }

  @override
  Future<void> deleteFile(String fileId) async {
    _begin('deleteFile', 'DELETE /v1/files/$fileId');
    filesCompleted.remove(fileId);
    _end('deleteFile', null);
  }
}
