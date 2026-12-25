// test/core/widgets/area_suggest_field_test.dart
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/location/area.dart';
import 'package:photobooking/data/location/fake_area_catalog_repository.dart';

import 'widget_host.dart';

/// Counts the requests the field sends.
class _CountingRepository extends FakeAreaCatalogRepository {
  final queries = <String>[];

  @override
  Future<List<AreaOption>> suggest(
    String query, {
    String? parentCode,
    int limit = 8,
  }) {
    queries.add(query);
    return super.suggest(query, parentCode: parentCode, limit: limit);
  }
}

Widget _field(
  _CountingRepository repo, {
  required List<AreaOption?> picks,
  List<bool>? pending,
  Brightness brightness = Brightness.dark,
  double width = 390,
  double textScale = 1.0,
}) => hostWidget(
  AreaSuggestField(
    fieldKey: const Key('f'),
    repository: repo,
    label: 'Thành phố',
    onChanged: picks.add,
    onPendingChanged: pending?.add,
  ),
  brightness: brightness,
  width: width,
  textScale: textScale,
);

void main() {
  testWidgets('"can tho" lists Cần Thơ after the 300 ms pause, one request', (
    tester,
  ) async {
    final repo = _CountingRepository();
    await tester.pumpWidget(_field(repo, picks: []));
    await tester.enterText(find.byKey(const Key('f')), 'c');
    await tester.enterText(find.byKey(const Key('f')), 'can');
    await tester.enterText(find.byKey(const Key('f')), 'can tho');
    await tester.pump(const Duration(milliseconds: 250));
    expect(repo.queries, isEmpty);
    expect(find.text('Cần Thơ'), findsNothing);
    await tester.pump(const Duration(milliseconds: 60));
    await tester.pump();
    expect(repo.queries, ['can tho']);
    expect(find.text('Cần Thơ'), findsOneWidget);
  });

  testWidgets('selecting Cần Thơ returns can-tho and fills the text', (
    tester,
  ) async {
    final repo = _CountingRepository();
    final picks = <AreaOption?>[];
    final pending = <bool>[];
    await tester.pumpWidget(_field(repo, picks: picks, pending: pending));
    await tester.enterText(find.byKey(const Key('f')), 'can tho');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    expect(pending, [true]);
    await tester.tap(find.byKey(const Key('suggest-can-tho')));
    await tester.pumpAndSettle();
    expect(picks.last?.id, 'can-tho');
    expect(pending, [true, false]);
    expect(find.widgetWithText(TextField, 'Cần Thơ'), findsOneWidget);
    expect(find.text('Chọn một địa điểm trong danh sách'), findsNothing);
  });

  testWidgets('unpicked text such as "xyz" stays invalid', (tester) async {
    final repo = _CountingRepository();
    final picks = <AreaOption?>[];
    final pending = <bool>[];
    await tester.pumpWidget(_field(repo, picks: picks, pending: pending));
    await tester.enterText(find.byKey(const Key('f')), 'xyz');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(find.text('Chọn một địa điểm trong danh sách'), findsOneWidget);
    expect(pending.last, isTrue);
    expect(picks.whereType<AreaOption>(), isEmpty);
  });

  testWidgets('editing a picked name drops the pick', (tester) async {
    final repo = _CountingRepository();
    final picks = <AreaOption?>[];
    await tester.pumpWidget(_field(repo, picks: picks));
    await tester.enterText(find.byKey(const Key('f')), 'can tho');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();
    await tester.tap(find.byKey(const Key('suggest-can-tho')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('f')), 'Cần Thơ 2');
    await tester.pump();
    expect(picks.last, isNull);
    expect(find.text('Chọn một địa điểm trong danh sách'), findsOneWidget);
  });

  testWidgets('a field with an initial area shows it as picked', (
    tester,
  ) async {
    final repo = _CountingRepository();
    await tester.pumpWidget(
      hostWidget(
        AreaSuggestField(
          repository: repo,
          label: 'Thành phố',
          initial: fakeSeedAreas[4].area,
          onChanged: (_) {},
        ),
      ),
    );
    expect(find.widgetWithText(TextField, 'Cần Thơ'), findsOneWidget);
    expect(find.text('Chọn một địa điểm trong danh sách'), findsNothing);
  });

  for (final b in Brightness.values) {
    testWidgets('fits 320dp at 1.3x with suggestions, ${b.name}', (
      tester,
    ) async {
      final repo = _CountingRepository();
      await tester.pumpWidget(
        _field(repo, picks: [], brightness: b, width: 320, textScale: 1.3),
      );
      await tester.enterText(find.byKey(const Key('f')), 'can tho');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('Cần Thơ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
