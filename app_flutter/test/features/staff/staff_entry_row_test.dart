import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/features/staff/staff_entry_row.dart';

import '../../support/screen_host.dart';
import '../../support/staff_world.dart';

void main() {
  final entry = find.byKey(const Key('open-staff-home'));

  Future<void> pump(WidgetTester tester, FakeStaffWorld w) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: StaffEntryRow()),
        ),
        GoRoute(
          path: '/internal/staff',
          builder: (_, _) => const Text('STAFF'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      screenRouterApp(router: router, overrides: w.overrides),
    );
    await FakeStaffWorld.settle(tester);
  }

  for (final role in ['admin', 'finance', 'support', 'sales']) {
    testWidgets('$role: opens S23.09 and has asked no queue', (tester) async {
      final w = FakeStaffWorld(role: role);
      await pump(tester, w);
      expect(find.text('Việc nội bộ'), findsOneWidget);
      expect(w.staffCalls, ['GET /v1/staff/me']);
      await tester.tap(entry);
      await FakeStaffWorld.settle(tester);
      expect(find.text('STAFF'), findsOneWidget);
    });
  }

  testWidgets('shown while locked, without a staff call', (tester) async {
    final w = FakeStaffWorld()..stepUp = true;
    await pump(tester, w);
    expect(entry, findsOneWidget);
    expect(w.staffCalls, isEmpty);
  });

  for (final role in [null, 'creator', 'someone_new']) {
    testWidgets('role $role: no row and no staff call', (tester) async {
      final w = FakeStaffWorld(role: role);
      await pump(tester, w);
      expect(w.api.calls, contains('GET /v1/me/staff-role'));
      expect(entry, findsNothing);
      expect(find.text('Việc nội bộ'), findsNothing);
      expect(w.staffCalls, isEmpty);
    });
  }

  testWidgets('hidden while loading and when the server is out of reach', (
    tester,
  ) async {
    final w = FakeStaffWorld();
    w.api.routes['GET /v1/me/staff-role'] = (_) =>
        throw http.ClientException('down');
    await pump(tester, w);
    expect(entry, findsNothing);
    expect(w.staffCalls, isEmpty);
  });

  testWidgets('a sign-out hides it', (tester) async {
    final w = FakeStaffWorld();
    await pump(tester, w);
    expect(entry, findsOneWidget);
    await w.auth.signOut();
    await tester.pump();
    await tester.pump();
    expect(entry, findsNothing);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StaffEntryRow)),
    );
    expect(container.read(staffEntryVisibleProvider), isFalse);
  });
}
