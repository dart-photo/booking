import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/features/startup/config_error_screen.dart';

void main() {
  testWidgets(
    'ConfigErrorScreen shows the retry button once and calls onRetry once on '
    'a double tap',
    (tester) async {
      var calls = 0;
      final pending = Completer<void>();
      await tester.pumpWidget(
        ConfigErrorApp(
          onRetry: () {
            calls++;
            return pending.future;
          },
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa tải được dữ liệu ứng dụng'), findsOneWidget);
      final retry = find.byKey(const Key('config-retry'));
      expect(retry, findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);

      await tester.tap(retry);
      await tester.pump();
      await tester.tap(retry, warnIfMissed: false);
      await tester.pump();
      expect(calls, 1);

      pending.complete();
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pump();
      expect(calls, 2);
    },
  );
}
