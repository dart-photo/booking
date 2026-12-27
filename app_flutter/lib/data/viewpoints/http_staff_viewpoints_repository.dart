// lib/data/viewpoints/http_staff_viewpoints_repository.dart
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/data/viewpoints/viewpoint_wire.dart';
import 'package:photobooking/data/viewpoints/viewpoints_repository.dart';

/// The collector API over HTTP (`/v1/staff/*`, `/v1/me/staff-role`, `/v1/files`).
class HttpStaffViewpointsRepository implements StaffViewpointsRepository {
  HttpStaffViewpointsRepository({
    required this.api,
    this.storeClient,
    this.storeTimeout = const Duration(seconds: 120),
  });

  final ApiClient api;
  final http.Client? storeClient;
  final Duration storeTimeout;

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
  }) async => fileTicketFromJson(
    await api.post(ApiPaths.files, {
      'purpose': purpose.code,
      'contentType': 'image/jpeg',
      'size': sizeBytes,
    }, idempotencyKey: idempotencyKey),
  );

  @override
  Future<int> postToStore(FileTicket ticket, File jpeg) async {
    final request = http.MultipartRequest('POST', ticket.url);
    request.fields.addAll(ticket.fields);
    request.files.add(
      http.MultipartFile(
        'file',
        jpeg.openRead(),
        await jpeg.length(),
        filename: 'image.jpg',
      ),
    );
    final client = storeClient ?? http.Client();
    try {
      final res = await client.send(request).timeout(storeTimeout);
      await res.stream.drain<void>().timeout(storeTimeout);
      return res.statusCode;
    } on TimeoutException {
      throw const ApiException(0, ApiException.network);
    } on http.ClientException {
      throw const ApiException(0, ApiException.network);
    } on SocketException {
      throw const ApiException(0, ApiException.network);
    } finally {
      if (storeClient == null) client.close();
    }
  }

  @override
  Future<FileState> completeFile(String fileId) async => fileStateFromJson(
    await api.post(ApiPaths.fileComplete(fileId), const {}),
  );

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
