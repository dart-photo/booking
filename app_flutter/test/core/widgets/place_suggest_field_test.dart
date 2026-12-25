// test/core/widgets/place_suggest_field_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/location/fake_place_repository.dart';
import 'package:photobooking/data/location/place_repository.dart';

import 'widget_host.dart';

PlaceSuggestion _place(String id, String name, {bool recent = false}) =>
    PlaceSuggestion(
      kind: PlaceKind.hotPlace,
      id: id,
      name: name,
      areaCode: 'hn',
      areaName: 'Hà Nội',
      placeKind: 'park',
      lat: 21.0285,
      lng: 105.8523,
      coverUrl: null,
      recent: recent,
    );

Widget _field(
  FakePlaceRepository repo, {
  String? areaCode = 'hn',
  List<PlaceSuggestion?>? picks,
  List<String>? texts,
  bool allowFreeText = false,
  List<bool>? pending,
  Brightness brightness = Brightness.dark,
  double width = 390,
  double textScale = 1.0,
}) => hostWidget(
  PlaceSuggestField(
    fieldKey: const Key('f'),
    repository: repo,
    areaCode: areaCode,
    label: 'Địa điểm',
    allowFreeText: allowFreeText,
    onChanged: (p) => picks?.add(p),
    onText: texts?.add,
    onPendingChanged: pending?.add,
  ),
  brightness: brightness,
  width: width,
  textScale: textScale,
);

void main() {
  testWidgets('area hn lists Hồ Gươm before any keystroke', (tester) async {
    final repo = FakePlaceRepository();
    await tester.pumpWidget(_field(repo));
    expect(find.text('Hồ Gươm'), findsNothing);
    await tester.tap(find.byKey(const Key('f')));
    await tester.pumpAndSettle();
    expect(find.text('Hồ Gươm'), findsOneWidget);
    expect(find.text('Phố cổ Hà Nội'), findsOneWidget);
    expect(find.text('Phố đi bộ Bùi Viện'), findsNothing);
    expect(repo.calls.single.areaCode, 'hn');
    expect(repo.calls.single.q, isEmpty);
  });

  testWidgets('a recent pick is listed first, tagged, and touched on select', (
    tester,
  ) async {
    final repo = FakePlaceRepository([
      _place('ho-guom', 'Hồ Gươm'),
      _place('ho-tay', 'Hồ Tây', recent: true),
    ]);
    final picks = <PlaceSuggestion?>[];
    await tester.pumpWidget(_field(repo, picks: picks));
    await tester.tap(find.byKey(const Key('f')));
    await tester.pumpAndSettle();
    expect(find.text('Đã chọn gần đây · Hà Nội'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Hồ Tây')).dy,
      lessThan(tester.getTopLeft(find.text('Hồ Gươm')).dy),
    );

    await tester.tap(find.byKey(const Key('suggest-hot_place-ho-tay')));
    await tester.pumpAndSettle();
    expect(repo.touched, [(PlaceKind.hotPlace, 'ho-tay')]);
    expect(picks.last?.id, 'ho-tay');
    expect(find.widgetWithText(TextField, 'Hồ Tây'), findsOneWidget);
  });

  testWidgets('typing sends one request per pause and narrows the list', (
    tester,
  ) async {
    final repo = FakePlaceRepository();
    await tester.pumpWidget(_field(repo));
    await tester.enterText(find.byKey(const Key('f')), 'h');
    await tester.enterText(find.byKey(const Key('f')), 'ho g');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(repo.calls.map((c) => c.q), ['ho g']);
    expect(find.text('Hồ Gươm'), findsOneWidget);
    expect(find.text('Phố cổ Hà Nội'), findsNothing);
  });

  testWidgets('without free text, unpicked text is invalid', (tester) async {
    final repo = FakePlaceRepository();
    final pending = <bool>[];
    await tester.pumpWidget(_field(repo, pending: pending));
    await tester.enterText(find.byKey(const Key('f')), 'xyz');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Chọn một địa điểm trong danh sách'), findsOneWidget);
    expect(pending.last, isTrue);
  });

  testWidgets('free-text mode accepts typed text', (tester) async {
    final repo = FakePlaceRepository();
    final texts = <String>[];
    final pending = <bool>[];
    await tester.pumpWidget(
      _field(repo, allowFreeText: true, texts: texts, pending: pending),
    );
    await tester.enterText(
      find.byKey(const Key('f')),
      '12 Hàng Bạc, nhà riêng',
    );
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(texts.last, '12 Hàng Bạc, nhà riêng');
    expect(find.text('Chọn một địa điểm trong danh sách'), findsNothing);
    expect(pending, isEmpty);
  });

  for (final b in Brightness.values) {
    testWidgets('fits 320dp at 1.3x with the hot places, ${b.name}', (
      tester,
    ) async {
      final repo = FakePlaceRepository([
        _place('ho-guom', 'Hồ Gươm', recent: true),
        _place('ho-tay', 'Hồ Tây'),
      ]);
      await tester.pumpWidget(
        _field(repo, brightness: b, width: 320, textScale: 1.3),
      );
      await tester.tap(find.byKey(const Key('f')));
      await tester.pumpAndSettle();
      expect(find.text('Hồ Gươm'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
