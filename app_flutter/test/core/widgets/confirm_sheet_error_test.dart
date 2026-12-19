import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/l10n/app_localizations.dart';

import 'widget_host.dart';

class _Friendly implements UserFacingError {
  @override
  String get userMessage => 'Không gửi được. Thử lại nhé.';
}

void main() {
  testWidgets('shows userMessage for UserFacingError', (tester) async {
    await tester.pumpWidget(
      hostWidget(
        Builder(
          builder: (context) => ElevatedButton(
            onPressed: () {
              showConfirmSheet(
                context,
                title: 'Xác nhận?',
                confirmLabel: 'Đồng ý',
                keepLabel: 'Huỷ',
                onConfirm: () async => throw _Friendly(),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đồng ý'));
    await tester.pumpAndSettle();

    expect(find.text('Không gửi được. Thử lại nhé.'), findsOneWidget);
  });

  testWidgets('maps unknown errors to errorGeneric instead of raw text', (
    tester,
  ) async {
    late AppLocalizations l;
    await tester.pumpWidget(
      hostWidget(
        Builder(
          builder: (context) {
            l = AppLocalizations.of(context);
            return ElevatedButton(
              onPressed: () {
                showConfirmSheet(
                  context,
                  title: 'Xác nhận?',
                  confirmLabel: 'Đồng ý',
                  keepLabel: 'Huỷ',
                  onConfirm: () async =>
                      throw Exception('internal: stack at /srv/x.ts:12'),
                );
              },
              child: const Text('Open'),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Đồng ý'));
    await tester.pumpAndSettle();

    expect(find.textContaining('/srv/x.ts'), findsNothing);
    expect(find.text(l.errorGeneric), findsOneWidget);
  });
}
