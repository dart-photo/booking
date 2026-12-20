// lib/data/photographer/http_service_package_repository.dart
import 'dart:async';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/refetch_stream.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/photographer/service_package.dart';

/// `ServicePackageRepository` over the API: the owner's packages (hidden ones
/// included) and the `/v1/me/photographer/services` writes. [watchMine] reads
/// again after each write of this repository.
class HttpServicePackageRepository implements ServicePackageRepository {
  HttpServicePackageRepository(this._api);
  final ApiClient _api;

  final _changes = StreamController<String>.broadcast();

  Future<List<ServicePackage>> _list(String uid) async {
    final json = await _api.get(
      ApiPaths.photographerServices(uid),
      query: {'includeInactive': 'true'},
    );
    if (json is! List) throw const ApiException(200, ApiException.malformed);
    return sortedPackages([for (final item in json) ?packageFromJson(item)]);
  }

  @override
  Stream<List<ServicePackage>> watchMine(String uid) =>
      refetchOn(() => _list(uid), _changes.stream.where((u) => u == uid));

  @override
  Future<ServicePackage> add(String uid, ServicePackageInput input) async {
    final json = await _api.post(
      ApiPaths.myServices,
      packageToJson(input),
      idempotencyKey: newUlid(),
    );
    final created = packageFromJson(json);
    if (created == null) throw const ApiException(201, ApiException.malformed);
    _changes.add(uid);
    return created;
  }

  Future<void> _patch(String uid, String id, Map<String, Object?> body) async {
    await _api.patch(ApiPaths.myService(id), body);
    _changes.add(uid);
  }

  @override
  Future<void> update(String uid, String id, ServicePackageInput input) =>
      _patch(uid, id, packageToJson(input));

  @override
  Future<void> hide(String uid, String id) => setActive(uid, id, false);

  @override
  Future<void> setActive(String uid, String id, bool active) =>
      _patch(uid, id, {'active': active});

  @override
  Future<void> reorder(String uid, List<String> idsInOrder) async {
    await _api.put(ApiPaths.myServiceOrder, {'ids': idsInOrder});
    _changes.add(uid);
  }
}
