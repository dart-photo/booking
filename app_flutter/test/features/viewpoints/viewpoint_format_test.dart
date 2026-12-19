import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/map/geo.dart';
import 'package:photobooking/data/viewpoints/viewpoint.dart';
import 'package:photobooking/features/viewpoints/viewpoint_format.dart';
import 'package:photobooking/l10n/app_localizations_vi.dart';

PublicViewpoint _vp(
  String id, {
  String name = 'Chỗ',
  String? shortName,
  int? pinnedRank,
  int? elevationM,
  String? floorCode,
}) => PublicViewpoint(
  id: id,
  name: name,
  shortName: shortName,
  pinnedRank: pinnedRank,
  elevationM: elevationM,
  floorCode: floorCode,
  point: const MapPoint(lat: 16, lng: 108),
);

const _floors = [
  SpotFloor(code: 'T3', name: 'Tầng 3', heightM: 13.5),
  SpotFloor(code: 'T2', name: 'Tầng 2', heightM: 9),
  SpotFloor(code: 'T1', name: 'Tầng 1', heightM: 4.5),
];

List<String> _ids(List<PublicViewpoint> v) => [for (final x in v) x.id];

void main() {
  final l = AppLocalizationsVi();

  test('formatMeters groups with a dot', () {
    expect(formatMeters(1411), '1.411 m');
    expect(formatMeters(87), '87 m');
  });

  test('headingLabel: 8 directions centred on north', () {
    expect(headingLabel(l, 0), 'Bắc');
    expect(headingLabel(l, 22), 'Bắc');
    expect(headingLabel(l, 23), 'Đông bắc');
    expect(headingLabel(l, 225), 'Tây nam');
    expect(headingLabel(l, 337), 'Tây bắc');
    expect(headingLabel(l, 338), 'Bắc');
    expect(headingLabel(l, 359), 'Bắc');
  });

  test('bestTimeLabel', () {
    expect(bestTimeLabel(l, BestTime.sunrise), 'Bình minh');
    expect(bestTimeLabel(l, BestTime.night), 'Tối');
  });

  test('monthsLabel', () {
    expect(monthsLabel(l, [1, 2, 3, 4]), 'Tháng 1–4');
    expect(monthsLabel(l, [11, 12, 1, 2]), 'Tháng 11–2');
    expect(monthsLabel(l, [1, 3, 5]), 'Tháng 1, 3, 5');
    expect(monthsLabel(l, [7]), 'Tháng 7');
    expect(monthsLabel(l, []), isNull);
  });

  test('bestNow uses Vietnam time windows', () {
    // 06:00 VN = 23:00 UTC the day before.
    final sixVn = DateTime.utc(2026, 10, 14, 23);
    expect(bestNow([BestTime.sunrise], sixVn), isTrue);
    expect(bestNow([BestTime.sunrise], sixVn.add(const Duration(hours: 1))),
        isFalse);
    expect(bestNow([BestTime.morning], sixVn.add(const Duration(hours: 1))),
        isTrue);
    final twentyThreeVn = DateTime.utc(2026, 10, 15, 16);
    expect(bestNow([BestTime.night], twentyThreeVn), isTrue);
    final fourFiftyNineVn = DateTime.utc(2026, 10, 14, 21, 59);
    expect(bestNow([BestTime.night], fourFiftyNineVn), isTrue);
    expect(bestNow([BestTime.sunrise], fourFiftyNineVn), isFalse);
    expect(bestNow(const [], sixVn), isFalse);
  });

  group('orderViewpoints (D13)', () {
    final vps = [
      _vp('a', elevationM: 1411, pinnedRank: 1),
      _vp('b', elevationM: 1488),
      _vp('c', elevationM: 1460),
      _vp('d'),
      _vp('e', elevationM: 1387),
      _vp('f', pinnedRank: 2),
      _vp('g', pinnedRank: 2),
    ];

    test('pinned by rank then id, then elevation descending, null last', () {
      expect(_ids(orderViewpoints(vps, const [])),
          ['a', 'f', 'g', 'b', 'c', 'e', 'd']);
    });

    test('pinnedFirst false is "Cao nhất"', () {
      expect(_ids(orderViewpoints(vps, const [], pinnedFirst: false)).first,
          'b');
    });

    test('floored spot orders the rest by floor position then name', () {
      final fl = [
        _vp('x1', name: 'B', floorCode: 'T1'),
        _vp('x3', name: 'A', floorCode: 'T3'),
        _vp('xn', name: 'Z'),
        _vp('x3b', name: 'C', floorCode: 'T3'),
      ];
      expect(_ids(orderViewpoints(fl, _floors)), ['x3', 'x3b', 'x1', 'xn']);
    });
  });

  test('labels prefer shortName', () {
    expect(vpLabel(_vp('a', name: 'Dài', shortName: 'Ngắn')), 'Ngắn');
    expect(vpLabel(_vp('a', name: 'Dài')), 'Dài');
  });

  test('pinLabel (D14)', () {
    final out = _vp('a', name: 'Cầu', shortName: 'Cầu Vàng', elevationM: 1411);
    expect(pinLabel(out), '1.411 m · Cầu Vàng');
    final inn = _vp('b', name: 'Kính', floorCode: 'T3');
    expect(pinLabel(inn, floor: _floors.first), 'T3 · Kính');
    expect(pinLabel(inn, floor: _floors.first, selectedFloor: false), 'T3');
  });
}
