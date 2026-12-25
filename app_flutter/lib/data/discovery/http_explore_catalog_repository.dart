// lib/data/discovery/http_explore_catalog_repository.dart
import 'package:photobooking/data/discovery/explore_catalog.dart';
import 'package:photobooking/data/discovery/explore_catalog_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';

/// `ExploreCatalogRepository` over the API (#52): the server's view of active
/// services per specialty (R6) replaces `catalog/explore`.
class HttpExploreCatalogRepository implements ExploreCatalogRepository {
  HttpExploreCatalogRepository(this._api);
  final ApiClient _api;

  @override
  Future<ExploreCatalog> load() async {
    final json = await _api.get(ApiPaths.exploreCatalog);
    final items = json is Map && json['items'] is List
        ? json['items'] as List
        : const [];
    return ExploreCatalog({
      for (final i in items)
        if (i is Map && i['specialty'] is String)
          i['specialty'] as String: ExploreCategoryStat(
            serviceCount: i['serviceCount'] is int
                ? i['serviceCount'] as int
                : 0,
            coverUrl: i['coverUrl'] as String?,
          ),
    });
  }
}
