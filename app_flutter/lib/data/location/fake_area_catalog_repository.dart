import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/location/area_catalog_repository.dart';
import 'package:photobooking/data/location/fallback_areas.dart';

/// An area with its province and the names people type for it.
class FakeAreaRow {
  const FakeAreaRow(this.area, {this.parentCode, this.aliases = const []});
  final AreaOption area;
  final String? parentCode;
  final List<String> aliases;
}

/// Mirrors the codes of the booking-be seed that the contract needs.
const fakeSeedAreas = <FakeAreaRow>[
  FakeAreaRow(
    AreaOption(id: 'hcm', name: 'TP. Hồ Chí Minh', lat: 10.7769, lng: 106.7009),
    aliases: [
      'hcm',
      'sg',
      'sai gon',
      'tphcm',
      'binh duong',
      'ba ria vung tau',
      'vung tau',
    ],
  ),
  FakeAreaRow(
    AreaOption(id: 'hn', name: 'Hà Nội', lat: 21.0285, lng: 105.8542),
    aliases: ['hn', 'ha noi'],
  ),
  FakeAreaRow(
    AreaOption(id: 'dn', name: 'Đà Nẵng', lat: 16.0544, lng: 108.2022),
    aliases: ['dn', 'da nang', 'quang nam'],
  ),
  FakeAreaRow(
    AreaOption(id: 'hue', name: 'Huế', lat: 16.4637, lng: 107.5909),
    aliases: ['hue'],
  ),
  FakeAreaRow(
    AreaOption(id: 'can-tho', name: 'Cần Thơ', lat: 10.0452, lng: 105.7469),
    aliases: ['ct'],
  ),
  FakeAreaRow(
    AreaOption(id: 'hai-phong', name: 'Hải Phòng', lat: 20.8449, lng: 106.6881),
    aliases: ['hp'],
  ),
  FakeAreaRow(
    AreaOption(id: 'lam-dong', name: 'Lâm Đồng', lat: 11.9404, lng: 108.4583),
  ),
  FakeAreaRow(
    AreaOption(
      id:
          'hcm-'
          'q1',
      name: 'Quận 1, TP.HCM',
      lat: 10.7769,
      lng: 106.7009,
    ),
    parentCode: 'hcm',
    aliases: ['q1', 'quan 1'],
  ),
  FakeAreaRow(
    AreaOption(id: 'da-lat', name: 'Đà Lạt', lat: 11.9404, lng: 108.4583),
    parentCode: 'lam-dong',
    aliases: ['dl'],
  ),
];

class FakeAreaCatalogRepository implements AreaCatalogRepository {
  FakeAreaCatalogRepository([this.rows = fakeSeedAreas]);

  final List<FakeAreaRow> rows;

  Map<String, List<String>> get _aliases => {
    for (final r in rows) r.area.id: r.aliases,
  };

  @override
  Future<List<AreaOption>> suggest(
    String query, {
    String? parentCode,
    int limit = 8,
  }) async => matchAreas(
    [
      for (final r in rows)
        if (parentCode == null || r.parentCode == parentCode) r.area,
    ],
    query,
    aliases: _aliases,
    limit: limit.clamp(1, 20),
  );

  @override
  Future<List<AreaOption>> children(String parentCode) async => [
    for (final r in rows)
      if (r.parentCode == parentCode) r.area,
  ];

  @override
  Future<AreaOption?> byCode(String code) async {
    for (final r in rows) {
      if (r.area.id == code) return r.area;
    }
    return null;
  }

  @override
  Future<AreaOption?> resolve(String text) async {
    final q = normalizeAreaQuery(text);
    final hits = [
      for (final r in rows)
        if (normalizeAreaQuery(r.area.name) == q || r.aliases.contains(q))
          r.area,
    ];
    return hits.length == 1 ? hits.first : null;
  }
}
