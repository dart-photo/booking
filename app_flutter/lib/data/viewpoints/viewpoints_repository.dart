// lib/data/viewpoints/viewpoints_repository.dart
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/media/image_purpose.dart';
import 'package:photobooking/data/media/queue_file_api.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';

/// What every visitor sees: approved viewpoints of a spot (S29).
abstract interface class ViewpointsRepository {
  /// Approved viewpoints of [spotId]: last disk copy first (`fromDisk`), then
  /// the network, then a refetch on every `spot:<id>:viewpoints` event.
  /// Memory copies younger than 300 s are served without a request.
  /// Null when the spot is unknown or archived (404).
  Stream<SpotViewpoints?> watchSpot(String spotId);

  /// The spot holding [at] (`POST /v1/spots/lookup`, border first); null when
  /// there is none.
  Future<String?> spotAt(MapPoint at);
}

/// The internal collector: draft, upload, submit, review.
abstract interface class StaffViewpointsRepository implements QueueFileApi {
  /// `GET /v1/me/staff-role` (be#82, not staff-gated).
  Future<MyStaffRole> myStaffRole();
  Future<List<StaffMember>> staffMembers();
  Future<List<StaffSpotHit>> searchSpots({String? q, MapPoint? near});
  Future<SpotLayout> layout(String spotId);
  Future<ViewpointPage<StaffViewpoint>> listSpot(
    String spotId, {
    ViewpointStatus? status,
    String? after,
    int limit = 50,
  });
  Future<ViewpointPage<StaffViewpoint>> list({
    ViewpointStatus? status,
    bool mine = false,
    ListSort sort = ListSort.newest,
    String? after,
    int limit = 20,
  });
  Future<StaffViewpoint> create(
    String spotId,
    ViewpointFields fields,
    List<PhotoRef> photos, {
    required String clientId,
  });
  Future<StaffViewpoint> update(
    String id,
    ViewpointFields fields,
    List<PhotoRef> photos, {
    required int version,
  });
  Future<StaffViewpoint> submit(String id);
  Future<StaffViewpoint> review(
    String id, {
    required bool approve,
    String? reason,
  });
  Future<List<double?>> elevation(List<MapPoint> points);

  /// `PUT /v1/me`.
  Future<void> ensureProfile(AuthUser user);

  /// Without a [purpose] the file is an `ImagePurpose.viewpointPhoto`.
  @override
  Future<FileTicket> createPhotoFile({
    ImagePurpose purpose,
    required int sizeBytes,
    required String idempotencyKey,
  });
  Future<void> deleteFile(String fileId);
}
