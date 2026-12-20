// lib/data/content/http_service_repository.dart
import 'package:photobooking/data/content/content_repositories.dart';
import 'package:photobooking/data/content/http_post_repository.dart';
import 'package:photobooking/data/content/service_summary.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// A `ServicePackage` of the API as the customer-facing [ServiceSummary]; null
/// when it is not a usable package (no name, or a price that is not a
/// positive integer).
ServiceSummary? serviceSummaryFromJson(Object? json, String photographerId) {
  if (json is! Map) return null;
  final id = json['id'];
  final name = json['name'];
  final price = json['priceVnd'];
  if (id is! String || name is! String || price is! int || price <= 0) {
    return null;
  }
  int? int_(Object? v) => v is int ? v : null;
  String? str(Object? v) => v is String && v.isNotEmpty ? v : null;
  final duration = json['durationMinutes'];
  return ServiceSummary(
    id: id,
    photographerId: photographerId,
    name: name,
    specialtyId: str(json['specialtyId']),
    priceVnd: price,
    durationMinutes: duration is int ? duration : 60,
    photoCount: int_(json['photoCount']),
    editedCount: int_(json['editedCount']),
    deliveryDays: int_(json['deliveryDays']),
    coverUrl: str(json['coverUrl']),
    active: json['active'] != false,
  );
}

/// `ServiceRepository` over `listServices`.
class HttpServiceRepository implements ServiceRepository {
  HttpServiceRepository(this._api);
  final ApiClient _api;

  Future<List<ServiceSummary>> _list(
    String photographerId, {
    required bool includeInactive,
  }) async {
    final json = await _api.get(
      ApiPaths.photographerServices(photographerId),
      query: {if (includeInactive) 'includeInactive': 'true'},
    );
    if (json is! List) throw const ApiException(200, ApiException.malformed);
    return [
      for (final item in json) ?serviceSummaryFromJson(item, photographerId),
    ];
  }

  @override
  Future<ServiceSummary?> byId(String photographerId, String serviceId) async {
    if (!canName(photographerId) || !canName(serviceId)) return null;
    try {
      final all = await _list(photographerId, includeInactive: true);
      for (final s in all) {
        if (s.id == serviceId) return s;
      }
      return null;
    } on ApiException catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  @override
  Future<List<ServiceSummary>> activeFor(
    String photographerId, {
    int limit = 50,
  }) async {
    if (!canName(photographerId)) return const [];
    try {
      final all = await _list(photographerId, includeInactive: false);
      return [
        for (final s in all)
          if (s.active) s,
      ].take(clampPageSize(limit)).toList();
    } on ApiException catch (e) {
      if (e.code == 'not_found') return const [];
      rethrow;
    }
  }
}
