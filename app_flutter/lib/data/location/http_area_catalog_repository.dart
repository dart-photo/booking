import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/location/area_catalog_repository.dart';
import 'package:photobooking/data/location/fallback_areas.dart';

class _Row {
  const _Row(this.area, this.parentCode);
  final AreaOption area;
  final String? parentCode;
}

AreaOption _option(Map<String, Object?> m) => AreaOption(
  id: m['code']! as String,
  name: m['name']! as String,
  lat: (m['lat']! as num).toDouble(),
  lng: (m['lng']! as num).toDouble(),
);

_Row _row(Object? json) {
  if (json is! Map<String, Object?>) {
    throw const ApiException(200, ApiException.malformed);
  }
  try {
    return _Row(_option(json), json['parentCode'] as String?);
  } on Object {
    throw const ApiException(200, ApiException.malformed);
  }
}

List<_Row> _rows(Object? body) {
  final items = body is Map<String, Object?> ? body['items'] : null;
  if (items is! List) throw const ApiException(200, ApiException.malformed);
  return [for (final i in items) _row(i)];
}

/// [AreaCatalogRepository] over `GET /v1/areas*` (be#66).
///
/// The catalogue is read once and kept for [ttl] with its version (`ETag`);
/// after that one conditional request either keeps it (`304`) or replaces it.
/// Suggestions are cached per query for [ttl]. When the API cannot be reached
/// the repository answers from what it has already received; with nothing
/// received it answers from [fallbackAreas], which are never mixed with API
/// data.
class HttpAreaCatalogRepository implements AreaCatalogRepository {
  HttpAreaCatalogRepository(
    this._api, {
    this.ttl = const Duration(hours: 24),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final ApiClient _api;
  final Duration ttl;
  final DateTime Function() _now;

  List<_Row>? _catalog;
  String? _version;
  DateTime? _catalogAt;

  /// Every area the API has sent, by code.
  final _known = <String, _Row>{};
  final _suggestions = <String, (DateTime, List<AreaOption>)>{};

  bool _fresh(DateTime? at) => at != null && _now().difference(at) < ttl;

  void _remember(Iterable<_Row> rows) {
    for (final r in rows) {
      _known[r.area.id] = r;
    }
  }

  /// The full catalogue, fetched or revalidated when due; null when there is
  /// none and the API cannot be reached.
  Future<List<_Row>?> _catalogue() async {
    final cached = _catalog;
    if (cached != null && _fresh(_catalogAt)) return cached;
    try {
      final first = await _api.getConditional(
        ApiPaths.areas,
        query: const {'limit': '100'},
        ifNoneMatch: cached == null ? null : _version,
      );
      if (first.notModified && cached != null) {
        _catalogAt = _now();
        return cached;
      }
      final rows = <_Row>[];
      Object? body = first.body;
      while (true) {
        rows.addAll(_rows(body));
        final next = body is Map<String, Object?> ? body['next'] : null;
        if (next is! String) break;
        body = await _api.get(
          ApiPaths.areas,
          query: {'limit': '100', 'after': next},
        );
      }
      if (first.etag != _version) _suggestions.clear();
      _catalog = rows;
      _version = first.etag;
      _catalogAt = _now();
      _remember(rows);
      return rows;
    } on ApiException {
      return cached;
    }
  }

  List<AreaOption> _offline(String query, String? parentCode, int limit) {
    final source = _catalog != null || _known.isNotEmpty
        ? [
            for (final r in (_catalog ?? _known.values))
              if (parentCode == null || r.parentCode == parentCode) r.area,
          ]
        : fallbackAreas;
    return matchAreas(
      source,
      query,
      aliases: identical(source, fallbackAreas)
          ? fallbackAreaAliases
          : const {},
      limit: limit,
    );
  }

  @override
  Future<List<AreaOption>> suggest(
    String query, {
    String? parentCode,
    int limit = 8,
  }) async {
    final q = query.trim();
    if (normalizeAreaQuery(q).length < 2) return const [];
    final key = '${q.toLowerCase()}|${parentCode ?? ''}|$limit';
    final hit = _suggestions[key];
    if (hit != null && _fresh(hit.$1)) return hit.$2;
    try {
      final body = await _api.get(
        ApiPaths.areaSuggest,
        query: {'q': q, 'parent': ?parentCode, 'limit': '$limit'},
      );
      final rows = _rows(body);
      _remember(rows);
      final list = List<AreaOption>.unmodifiable([
        for (final r in rows) r.area,
      ]);
      _suggestions[key] = (_now(), list);
      return list;
    } on ApiException {
      return hit?.$2 ?? _offline(q, parentCode, limit);
    }
  }

  @override
  Future<List<AreaOption>> children(String parentCode) async {
    final catalog = await _catalogue();
    final rows = catalog ?? _known.values;
    return [
      for (final r in rows)
        if (r.parentCode == parentCode) r.area,
    ];
  }

  @override
  Future<AreaOption?> byCode(String code) async {
    await _catalogue();
    final known = _known[code];
    if (known != null) return known.area;
    try {
      final body = await _api.get(ApiPaths.area(code));
      return _row(body).area;
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      for (final a in fallbackAreas) {
        if (a.id == code && _known.isEmpty) return a;
      }
      return null;
    }
  }

  @override
  Future<AreaOption?> resolve(String text) async {
    final t = text.trim();
    if (t.isEmpty) return null;
    try {
      final body = await _api.get(ApiPaths.areaResolve, query: {'text': t});
      final code = body is Map<String, Object?> ? body['code'] : null;
      if (code is! String) {
        throw const ApiException(200, ApiException.malformed);
      }
      return await byCode(code);
    } on ApiException catch (e) {
      if (e.status != 0 && e.status != 200 && e.status < 500) return null;
      final hits = [
        for (final a in _offline(t, null, 20))
          if (normalizeAreaQuery(a.name) == normalizeAreaQuery(t)) a,
      ];
      return hits.length == 1 ? hits.first : null;
    }
  }
}
