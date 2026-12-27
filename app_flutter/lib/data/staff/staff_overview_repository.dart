// lib/data/staff/staff_overview_repository.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_json.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/staff/staff_queue.dart';

abstract interface class StaffOverviewRepository {
  /// The queue cards of the caller's role, in no particular order.
  Future<List<StaffQueueCard>> queues();
}

class HttpStaffOverviewRepository implements StaffOverviewRepository {
  const HttpStaffOverviewRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<StaffQueueCard>> queues() async =>
      StaffJson(await _api.get(StaffPaths.queues))
          .list('items', StaffQueueCard.fromJson);
}
