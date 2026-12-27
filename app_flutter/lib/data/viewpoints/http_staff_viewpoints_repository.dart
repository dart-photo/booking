// lib/data/viewpoints/http_staff_viewpoints_repository.dart
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/media/http_queue_file_api.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/queue_file_api.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

/// The collector API over HTTP (`/v1/staff/*`, `/v1/me/staff-role`, `/v1/files`).
class HttpStaffViewpointsRepository implements StaffViewpointsRepository {
  HttpStaffViewpointsRepository({required this.api, http.Client? storeClient})
    : _files = HttpQueueFileApi(api, storeClient: storeClient);

  final ApiClient api;
  final QueueFileApi _files;

  @override
  Future<MyStaffRole> myStaffRole() async =>
      myStaffRoleFromJson(await api.get(ApiPaths.myStaffRole));

  @override
  Future<List<StaffMember>> staffMembers() async =>
      staffMembersFromJson(await api.get(ViewpointPaths.staffMembers));

  @override
  Future<List<StaffSpotHit>> searchSpots({
    String? q,
    MapPoint? near,
  }) async => spotHitsFromJson(
    await api.get(
      ViewpointPaths.staffSpotSearch,
      query: {
        if (q != null && q.isNotEmpty) 'q': q,
        if (near != null)
          'near':
              '${near.lat.toStringAsFixed(5)},${near.lng.toStringAsFixed(5)}',
      },
    ),
  );

  @override
  Future<SpotLayout> layout(String spotId) async =>
      layoutFromJson(await api.get(ViewpointPaths.staffLayout(spotId)));

  @override
  Future<ViewpointPage<StaffViewpoint>> listSpot(
    String spotId, {
    ViewpointStatus? status,
    String? after,
    int limit = 50,
  }) async => staffPageFromJson(
    await api.get(
      ViewpointPaths.staffSpotViewpoints(spotId),
      query: {'status': ?status?.name, 'after': ?after, 'limit': '$limit'},
    ),
  );

  @override
  Future<ViewpointPage<StaffViewpoint>> list({
    ViewpointStatus? status,
    bool mine = false,
    ListSort sort = ListSort.newest,
    String? after,
    int limit = 20,
  }) async => staffPageFromJson(
    await api.get(
      ViewpointPaths.staffViewpoints,
      query: {
        'status': ?status?.name,
        if (mine) 'mine': 'true',
        if (sort != ListSort.newest) 'sort': sort.code,
        'after': ?after,
        'limit': '$limit',
      },
    ),
  );

  @override
  Future<StaffViewpoint> create(
    String spotId,
    ViewpointFields fields,
    List<PhotoRef> photos, {
    required String clientId,
  }) async => staffViewpointFromJson(
    await api.post(
      ViewpointPaths.staffSpotViewpoints(spotId),
      createViewpointBody(fields, photos, clientId: clientId),
      idempotencyKey: clientId,
    ),
  );

  @override
  Future<StaffViewpoint> update(
    String id,
    ViewpointFields fields,
    List<PhotoRef> photos, {
    required int version,
  }) async => staffViewpointFromJson(
    await api.patch(
      ViewpointPaths.staffViewpoint(id),
      updateViewpointBody(fields, photos, version: version),
    ),
  );

  @override
  Future<StaffViewpoint> submit(String id) async => staffViewpointFromJson(
    await api.post(ViewpointPaths.staffSubmit(id), const {}),
  );

  @override
  Future<StaffViewpoint> review(
    String id, {
    required bool approve,
    String? reason,
  }) async => staffViewpointFromJson(
    await api.post(ViewpointPaths.staffReview(id), reviewBody(approve, reason)),
  );

  @override
  Future<List<double?>> elevation(List<MapPoint> points) async =>
      elevationsFromJson(
        await api.get(
          ViewpointPaths.staffElevation,
          query: {
            'points': [
              for (final p in points)
                '${p.lat.toStringAsFixed(6)},${p.lng.toStringAsFixed(6)}',
            ].join(';'),
          },
        ),
      );

  @override
  Future<void> ensureProfile(AuthUser user) async {
    await api.put(ApiPaths.me, ensureProfileBody(user));
  }

  @override
  Future<FileTicket> createPhotoFile({
    ImagePurpose purpose = ImagePurpose.viewpointPhoto,
    required int sizeBytes,
    required String idempotencyKey,
  }) => _files.createPhotoFile(
    purpose: purpose,
    sizeBytes: sizeBytes,
    idempotencyKey: idempotencyKey,
  );

  @override
  Future<int> postToStore(FileTicket ticket, File jpeg) =>
      _files.postToStore(ticket, jpeg);

  @override
  Future<FileState> completeFile(String fileId) => _files.completeFile(fileId);

  @override
  Future<void> deleteFile(String fileId) async {
    try {
      await api.delete(ApiPaths.file(fileId));
    } on ApiException catch (e) {
      if (e.status == 404) return;
      rethrow;
    }
  }
}
