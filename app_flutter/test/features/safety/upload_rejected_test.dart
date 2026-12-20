import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/chat/chat_repository.dart';
import 'package:photobooking/data/clock/clock.dart';
import 'package:photobooking/data/media/upload_rejected.dart';
import 'package:photobooking/features/safety/upload_rejected.dart';
import 'package:photobooking/l10n/app_localizations.dart';

import '../../support/screen_host.dart';

final _now = DateTime.utc(2026, 12, 20, 10);
final _until = DateTime.utc(2026, 12, 20, 13, 31); // 20:31 in Vietnam

const _contact =
    'Ảnh có thông tin liên hệ (số điện thoại, Zalo, link, mã QR). '
    'Liên hệ chỉ mở sau khi thanh toán.';

/// A button that raises [error] through the shared helper, and a router with
/// the two screens the links open.
Widget _host(Object error) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showUploadRejection(context, error),
              child: const Text('go'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/help',
        builder: (_, _) => const Scaffold(body: Text('help screen')),
      ),
      GoRoute(
        path: '/settings/violations',
        builder: (_, _) => const Scaffold(body: Text('violations screen')),
      ),
    ],
  );
  return screenRouterApp(
    router: router,
    overrides: [clockProvider.overrideWithValue(() => _now)],
  );
}

void main() {
  testWidgets('contact-info refusal: the §4.8 message and "Xem quy định"', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const UploadRejected.contactInfo()));
    await tester.tap(find.text('go'));
    await tester.pump();
    expect(find.text(_contact), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.text('Xem quy định'));
    await tester.pumpAndSettle();
    expect(find.text('help screen'), findsOneWidget);
  });

  testWidgets('suspension: "tới {giờ}" today, "Xem chi tiết" opens S20.03', (
    tester,
  ) async {
    await tester.pumpWidget(_host(UploadRejected.suspended(_until)));
    await tester.tap(find.text('go'));
    await tester.pump();
    expect(
      find.text('Bạn tạm không tải được ảnh tới 20:31 hôm nay'),
      findsOneWidget,
    );
    await tester.pump(const Duration(milliseconds: 800));
    await tester.tap(find.text('Xem chi tiết'));
    await tester.pumpAndSettle();
    expect(find.text('violations screen'), findsOneWidget);
  });

  testWidgets('a suspension past today shows the date', (tester) async {
    await tester.pumpWidget(
      _host(UploadRejected.suspended(DateTime.utc(2026, 12, 27, 13))),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    expect(find.text('Bạn tạm không tải được ảnh tới 27/12'), findsOneWidget);
  });

  testWidgets('a chat error that wraps a refusal reads the same', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(const ChatException(ChatErrorCode.imageContact)),
    );
    await tester.tap(find.text('go'));
    await tester.pump();
    expect(find.text(_contact), findsOneWidget);
  });

  testWidgets('any other error is not handled and shows nothing', (
    tester,
  ) async {
    late bool handled;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    handled = showUploadRejection(context, StateError('x')),
                child: const Text('go'),
              ),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(screenRouterApp(router: router));
    await tester.tap(find.text('go'));
    await tester.pump();
    expect(handled, isFalse);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('UploadRejectionHost shows a controller-reported refusal', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home')),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [clockProvider.overrideWithValue(() => _now)],
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('vi'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) =>
              UploadRejectionHost(router: router, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.text('home')),
    );
    expect(
      container
          .read(uploadRejectionProvider.notifier)
          .report(const UploadRejected.contactInfo()),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Ảnh có thông tin liên hệ'), findsOneWidget);
    expect(
      container.read(uploadRejectionProvider.notifier).report(StateError('x')),
      isFalse,
    );
  });
}
