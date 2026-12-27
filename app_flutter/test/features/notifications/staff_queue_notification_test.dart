// test/features/notifications/staff_queue_notification_test.dart
//
// `staff_queue_due` (be#219) opens S23.09 through the whole app router: the
// push tap, the staff gate and the tab shell together.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/app/app.dart';
import 'package:photobooking/app/router.dart';
import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/notifications/app_notification.dart';
import 'package:photobooking/data/notifications/notification_providers.dart';
import 'package:photobooking/data/notifications/notification_repository.dart';
import 'package:photobooking/data/push/notification_permission.dart';
import 'package:photobooking/data/push/push_messaging.dart';
import 'package:photobooking/data/push/push_providers.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/notifications/push_open_handler.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/staff_home_screen.dart';

import '../../data/http/mock_api.dart';
import '../../support/discovery_world.dart';
import '../../support/fake_push.dart';
import '../../support/staff_world.dart';

const _reminder = PushOpen(target: staffHomePath, notificationId: 'n1');

/// The app root as `main.dart` builds it, with the push tap handler.
class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(pushOpenHandlerProvider);
    return MyApp(
      router: ref.watch(routerProvider),
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
    );
  }
}

void main() {
  final home = find.byType(StaffHomeScreen);
  final locked = find.byKey(const Key('staff-locked'));
  final wait = find.byKey(const Key('staff-wait'));

  late DiscoveryWorld app;
  late FakeStaffWorld staff;
  late FakePushMessaging push;
  late FakeNotificationRepository inbox;
  late ProviderContainer container;

  setUp(() async {
    app = DiscoveryWorld(clock: () => staff.now);
    await app.init();
    staff = FakeStaffWorld(uid: app.uid);
    push = FakePushMessaging();
    inbox = FakeNotificationRepository([
      AppNotification(
        id: 'n1',
        type: 'staff_queue_due',
        tab: NotificationTab.activity,
        category: NotificationCategory.booking,
        title: 'Việc nội bộ đến hạn',
        body: '3 việc đang chờ.',
        target: staffHomePath,
        createdAt: staff.now.subtract(const Duration(minutes: 5)),
      ),
    ]);
  });

  Future<void> start(WidgetTester tester) async {
    // Disposed with the tree, so the 12-hour timer ends with the test.
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          ...app.overrides,
          apiClientProvider.overrideWithValue(staff.api.api()),
          realtimeChannelProvider.overrideWithValue(FakeRealtimeChannel()),
          secureScreenProvider.overrideWithValue(staff.shield),
          pushMessagingProvider.overrideWithValue(push),
          notificationPermissionProvider.overrideWithValue(
            FakeNotificationPermission(NotificationPermissionStatus.granted),
          ),
          notificationRepositoryProvider.overrideWithValue(inbox),
        ],
        child: const _Root(),
      ),
    );
    container = ProviderScope.containerOf(tester.element(find.byType(_Root)));
    await FakeStaffWorld.settle(tester);
  }

  String at() => container
      .read(routerProvider)
      .routerDelegate
      .currentConfiguration
      .last
      .matchedLocation;

  void expectProfileOnly(WidgetTester tester) {
    expect(tester.takeException(), isNull);
    expect(at(), AppTab.profile.path);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(home, findsNothing);
    expect(locked, findsNothing);
    expect(wait, findsNothing);
    expect(staff.staffCalls, isEmpty);
  }

  testWidgets('app open: the inbox row opens S23.09', (tester) async {
    await start(tester);
    container.read(routerProvider).push<void>('/notifications');
    await FakeStaffWorld.settle(tester);
    await tester.tap(find.text('Việc nội bộ đến hạn'));
    await FakeStaffWorld.settle(tester);
    expect(home, findsOneWidget);
    expect(at(), staffHomePath);

    container.read(routerProvider).pop();
    await FakeStaffWorld.settle(tester);
    expect(at(), '/notifications');
  });

  testWidgets('app in the background: the push tap opens S23.09', (
    tester,
  ) async {
    await start(tester);
    push.emitOpened(_reminder);
    await FakeStaffWorld.settle(tester);
    expect(home, findsOneWidget);
    expect(at(), staffHomePath);
    expect(inbox.calls, contains('markRead:n1'));
  });

  testWidgets('app terminated: the push that starts it opens S23.09', (
    tester,
  ) async {
    push.initial = _reminder;
    await start(tester);
    expect(home, findsOneWidget);
    expect(at(), staffHomePath);
    expect(tester.takeException(), isNull);

    // Back goes to the app, not to the splash it started on.
    container.read(routerProvider).pop();
    await FakeStaffWorld.settle(tester);
    expect(at(), AppTab.home.path);
  });

  for (final cold in [false, true]) {
    testWidgets('locked, ${cold ? 'cold start' : 'background'}: the lock '
        'first, then S23.09', (tester) async {
      staff.stepUp = true;
      if (cold) push.initial = _reminder;
      await start(tester);
      if (!cold) push.emitOpened(_reminder);
      await FakeStaffWorld.settle(tester);
      expect(locked, findsOneWidget);
      expect(home, findsNothing);
      expect(staff.staffCalls, isEmpty);

      await tester.tap(find.text('Xác thực để mở'));
      await FakeStaffWorld.settle(tester);
      await tester.enterText(find.byType(TextField), 'password1');
      await tester.pump();
      staff.stepUp = false;
      await tester.tap(find.byKey(const Key('reauth-go')));
      await FakeStaffWorld.settle(tester);
      expect(app.auth.reauthentications, 1);
      expect(locked, findsNothing);
      expect(home, findsOneWidget);
      expect(at(), staffHomePath);
    });

    testWidgets('role lost, ${cold ? 'cold start' : 'background'}: Hồ sơ, no '
        'staff request', (tester) async {
      staff.role = null;
      if (cold) push.initial = _reminder;
      await start(tester);
      if (!cold) push.emitOpened(_reminder);
      await FakeStaffWorld.settle(tester);
      expectProfileOnly(tester);
    });
  }

  testWidgets('another account signs in: its tap never opens the staff '
      'screen', (tester) async {
    // The staff account signs out; the tap comes while nobody is signed in.
    await start(tester);
    final users = container.read(userRepositoryProvider);
    await app.auth.signOut();
    await FakeStaffWorld.settle(tester);
    staff.role = null; // What the server answers for the other account.
    staff.api.requests.clear();
    push.emitOpened(_reminder);
    await FakeStaffWorld.settle(tester);
    expect(home, findsNothing);

    final other = await app.auth.registerWithEmail('b@b.vn', 'password1', 'B');
    await users.ensureProfile(other);
    await users.setRole(other.uid, UserRole.customer);
    await FakeStaffWorld.settle(tester);
    expect(container.read(authStateProvider).value?.uid, other.uid);
    expect(staff.api.calls, contains('GET /v1/me/staff-role'));
    expectProfileOnly(tester);
  });
}
