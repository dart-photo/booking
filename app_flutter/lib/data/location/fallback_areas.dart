import 'package:photobooking/core/text_fold.dart';
import 'package:photobooking/data/location/area.dart';

/// The provinces offered when the API cannot be reached on the first load
/// (be#66). Never mixed with API data: once the API answered, only what it
/// sent is used.
const fallbackAreas = <AreaOption>[
  AreaOption(id: 'hcm', name: 'TP. Hồ Chí Minh', lat: 10.7769, lng: 106.7009),
  AreaOption(id: 'hn', name: 'Hà Nội', lat: 21.0285, lng: 105.8542),
  AreaOption(id: 'dn', name: 'Đà Nẵng', lat: 16.0544, lng: 108.2022),
  AreaOption(id: 'can-tho', name: 'Cần Thơ', lat: 10.0452, lng: 105.7469),
  AreaOption(id: 'hai-phong', name: 'Hải Phòng', lat: 20.8449, lng: 106.6881),
];

/// Short names people type for the [fallbackAreas], by code.
const fallbackAreaAliases = <String, List<String>>{
  'hcm': ['hcm', 'sg', 'sai gon', 'tphcm'],
  'hn': ['hn', 'ha noi'],
  'dn': ['dn', 'da nang'],
  'can-tho': ['ct'],
  'hai-phong': ['hp'],
};

final _prefixes = RegExp(r'^(?:tp\.|tp |thanh pho |tinh )\s*');

/// Folds [text] like the server: lower case, no accents, spaces collapsed,
/// and a leading "tp.", "tp ", "thanh pho" or "tinh" dropped.
String normalizeAreaQuery(String text) {
  var s = foldVietnamese(text).trim().replaceAll(RegExp(r'\s+'), ' ');
  s = s.replaceFirst(_prefixes, '');
  return s.replaceFirst(RegExp(r'^\.+'), '').trim();
}

/// [areas] matching [query], best first: an exact alias or name, a name
/// prefix, a word prefix, then an alias prefix. Empty for fewer than 2
/// characters. [aliases] maps an area code to the short names that find it.
List<AreaOption> matchAreas(
  Iterable<AreaOption> areas,
  String query, {
  Map<String, List<String>> aliases = const {},
  int limit = 8,
}) {
  final q = normalizeAreaQuery(query);
  if (q.length < 2) return const [];
  final ranked = <(int, AreaOption)>[];
  for (final a in areas) {
    final name = normalizeAreaQuery(a.name);
    final names = [for (final x in aliases[a.id] ?? const <String>[]) x];
    int? rank;
    if (name == q || names.contains(q)) {
      rank = 0;
    } else if (name.startsWith(q)) {
      rank = 1;
    } else if (name.split(RegExp(r'[^a-z0-9]+')).any((w) => w.startsWith(q))) {
      rank = 2;
    } else if (names.any((n) => n.startsWith(q))) {
      rank = 3;
    }
    if (rank != null) ranked.add((rank, a));
  }
  // List.sort is not stable; the index keeps catalogue order inside a rank.
  final indexed = [for (var i = 0; i < ranked.length; i++) (i, ranked[i])];
  indexed.sort((x, y) {
    final c = x.$2.$1.compareTo(y.$2.$1);
    return c != 0 ? c : x.$1.compareTo(y.$1);
  });
  return [for (final e in indexed.take(limit)) e.$2.$2];
}
