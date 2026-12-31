import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';

import '../../support/idle.dart';
import 'widget_host.dart';

const _tomato = Key('verdict-tomato');
const _brick = Key('verdict-brick');
const _flying = Key('verdict-throw-flying');
const _splat = Key('verdict-throw-splat');
const _crack = Key('verdict-throw-crack');
const _card = Key('card');

class _Form extends StatefulWidget {
  const _Form({this.onCardTap, this.target = true, this.compact = false});
  final VoidCallback? onCardTap;
  final bool target;
  final bool compact;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  VerdictKind? kind;
  int hits = 0;

  @override
  Widget build(BuildContext context) {
    final card = GestureDetector(
      onTap: widget.onCardTap,
      child: Container(key: _card, height: 70, color: Colors.grey),
    );
    return VerdictThrowArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          widget.target ? VerdictThrowTarget(child: card) : card,
          const SizedBox(height: 24),
          VerdictPad(
            kind: kind,
            hits: hits,
            compact: widget.compact,
            onChanged: (k, h) => setState(() {
              kind = k;
              hits = h;
            }),
          ),
          const Text('below'),
        ],
      ),
    );
  }
}

Future<void> _ms(WidgetTester tester, int ms) =>
    tester.pump(Duration(milliseconds: ms));

/// The system's "remove animations", as the app receives it.
void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void main() {
  testWidgets('a tomato flies to the card, splats there and is gone', (
    tester,
  ) async {
    await tester.pumpWidget(hostWidget(const _Form()));
    await tester.tap(find.byKey(_tomato));
    await tester.pump();
    final card = tester.getRect(find.byKey(_card));
    final start = tester.getCenter(find.byKey(_flying));
    expect(tester.getRect(find.byKey(_tomato)).contains(start), isTrue);
    await _ms(tester, 190);
    final mid = tester.getCenter(find.byKey(_flying));
    expect(mid.dy, lessThan(start.dy));
    expect(find.byKey(_splat), findsNothing);
    await _ms(tester, 300);
    expect(find.byKey(_flying), findsNothing);
    expect(find.byKey(_crack), findsNothing);
    expect(card.contains(tester.getCenter(find.byKey(_splat))), isTrue);
    await tester.pumpAndSettle();
    expect(find.byKey(_splat), findsNothing);
    await expectIdle(tester);
  });

  testWidgets('a brick lands later, cracks the card and shakes it', (
    tester,
  ) async {
    await tester.pumpWidget(hostWidget(const _Form()));
    final rest = tester.getRect(find.byKey(_card));
    await tester.tap(find.byKey(_brick));
    await tester.pump();
    await _ms(tester, 450); // a tomato would be on the card by now
    expect(find.byKey(_flying), findsOneWidget);
    await _ms(tester, 100);
    expect(find.byKey(_crack), findsOneWidget);
    expect(find.byKey(_splat), findsNothing);
    await _ms(tester, 50);
    expect(tester.getRect(find.byKey(_card)), isNot(rest));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.byKey(_card)), rest);
    expect(find.byKey(_crack), findsNothing);
    await expectIdle(tester);
  });

  testWidgets('quick taps all count; throws are limited and all end', (
    tester,
  ) async {
    await tester.pumpWidget(hostWidget(const _Form()));
    for (var i = 0; i < 25; i++) {
      await tester.tap(find.byKey(_tomato));
      await _ms(tester, 16);
      expect(
        find.byKey(_flying).evaluate().length +
            find.byKey(_splat).evaluate().length,
        lessThanOrEqualTo(kVerdictThrowsMax),
      );
    }
    expect(find.text('×25'), findsOneWidget);
    await tester.tap(find.byKey(_brick)); // the other side, mid-flight
    await tester.pumpAndSettle();
    expect(find.text('×1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await expectIdle(tester);
  });

  testWidgets('a throw moves no layout and blocks no tap', (tester) async {
    var taps = 0;
    await tester.pumpWidget(hostWidget(_Form(onCardTap: () => taps++)));
    final below = tester.getRect(find.text('below'));
    final area = tester.getSize(find.byType(VerdictThrowArea));
    await tester.tap(find.byKey(_tomato));
    await tester.pump();
    await _ms(tester, 450);
    expect(find.byKey(_splat), findsOneWidget);
    expect(tester.getRect(find.text('below')), below);
    expect(tester.getSize(find.byType(VerdictThrowArea)), area);
    await tester.tapAt(tester.getCenter(find.byKey(_splat)));
    expect(taps, 1);
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion: nothing flies, the mark fades in place', (
    tester,
  ) async {
    _reduceMotion(tester);
    await tester.pumpWidget(hostWidget(const _Form()));
    final rest = tester.getRect(find.byKey(_card));
    for (final (side, mark) in [(_tomato, _splat), (_brick, _crack)]) {
      double opacity() => tester
          .widget<Opacity>(
            find
                .ancestor(of: find.byKey(mark), matching: find.byType(Opacity))
                .first,
          )
          .opacity;
      await tester.tap(find.byKey(side));
      await tester.pump();
      expect(find.byKey(_flying), findsNothing);
      expect(opacity(), lessThan(0.1));
      final at = tester.getRect(find.byKey(mark));
      // Still there at 400 ms: the system setting must not rush the fade.
      await _ms(tester, 400);
      expect(opacity(), 1);
      expect(tester.getRect(find.byKey(mark)), at);
      expect(tester.getRect(find.byKey(_card)), rest);
      await tester.pumpAndSettle();
      expect(find.byKey(mark), findsNothing);
    }
    await expectIdle(tester);
  });

  testWidgets('the compact pad throws from its icon', (tester) async {
    await tester.pumpWidget(hostWidget(const _Form(compact: true)));
    await tester.tap(find.byKey(_brick));
    await tester.pump();
    final icon = tester.getCenter(
      find.descendant(
        of: find.byKey(_brick),
        matching: find.byType(VerdictIcon),
      ),
    );
    final start = tester.getCenter(find.byKey(_flying));
    expect((start - icon).distance, lessThan(4));
    await tester.pumpAndSettle();
  });

  testWidgets('adds nothing for screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(hostWidget(const _Form()));
    await tester.tap(find.byKey(_tomato));
    await tester.pump();
    await _ms(tester, 450);
    expect(find.semantics.byLabel(RegExp('Ném')), findsNWidgets(2));
    expect(find.semantics.byLabel('Ném cà chua, 1 lần'), findsOne);
    await tester.pumpAndSettle();
    handle.dispose();
  });

  testWidgets('without a target a tap still counts and nothing flies', (
    tester,
  ) async {
    await tester.pumpWidget(hostWidget(const _Form(target: false)));
    await tester.tap(find.byKey(_tomato));
    await tester.pump();
    expect(find.byKey(_flying), findsNothing);
    expect(find.text('×1'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('leaving the screen mid-flight is clean', (tester) async {
    await tester.pumpWidget(hostWidget(const _Form()));
    await tester.tap(find.byKey(_brick));
    await tester.pump();
    await _ms(tester, 200);
    await tester.pumpWidget(const SizedBox());
    await _ms(tester, 1000);
    expect(tester.takeException(), isNull);
  });
}
