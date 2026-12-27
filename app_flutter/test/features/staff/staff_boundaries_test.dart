// test/features/staff/staff_boundaries_test.dart
//
// The three outcomes of #195, seen from outside: which screens open and which
// requests leave the phone. What the source may contain is checked by
// test/data/staff/staff_operations_test.dart.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photobooking/app/app.dart';
import 'package:photobooking/app/router.dart';
import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/http/api_providers.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_award.dart';
import 'package:photobooking/data/staff/staff_file_repository.dart';
import 'package:photobooking/data/staff/staff_paths.dart';
import 'package:photobooking/data/staff/staff_report.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/features/auth/login_screen.dart';
import 'package:photobooking/features/profile/profile_tab.dart';
import 'package:photobooking/features/staff/inbox/staff_inbox_controller.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_controller.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';

import '../../data/http/mock_api.dart';
import '../../support/discovery_world.dart';
import '../../support/staff_app.dart';
import '../../support/staff_desks.dart';
import '../../support/staff_world.dart';

const _roleCall = 'GET /v1/me/staff-role';

/// Written out here and not taken from `staffQueuesOf`, so that a change of
/// the rule has to be made twice.
const _queuesOf = <String, Set<String>>{
  'admin': {
    'inbox',
    'reports',
    'disputes',
    'awards',
    'payouts',
    'refunds',
    'verifications',
  },
  'support': {'inbox', 'reports', 'disputes', 'awards', 'verifications'},
  'finance': {'payouts', 'refunds'},
  'sales': {'inbox'},
};

const _everyRole = {'GET /v1/staff/me', 'GET /v1/staff/overview/queues'};

/// The calls a walk through one queue makes: all that the phone may ask of it.
const _callsOf = <String, Set<String>>{
  'inbox': {
    'GET /v1/staff/support/counts',
    'GET /v1/staff/support/threads',
    'GET /v1/staff/support/threads/{id}',
    'POST /v1/staff/support/threads/{id}/assign',
    'POST /v1/staff/support/threads/{id}/reply',
    'POST /v1/staff/support/threads/{id}/notes',
    'POST /v1/staff/support/threads/{id}/close',
  },
  'reports': {
    'GET /v1/staff/reports',
    'GET /v1/staff/reports/{targetKey}',
    'GET /v1/staff/reports/{targetKey}/context',
    'POST /v1/staff/reports/{targetKey}/decide',
  },
  'disputes': {
    'GET /v1/staff/disputes',
    'GET /v1/staff/disputes/counts',
    'GET /v1/staff/disputes/{id}',
    'POST /v1/staff/platform/file-urls',
  },
  'awards': {
    'GET /v1/staff/awards',
    'GET /v1/staff/awards/{awardId}',
    'POST /v1/staff/awards/{awardId}/review',
    'POST /v1/staff/platform/file-urls',
  },
  'payouts': {
    'GET /v1/staff/payouts',
    'GET /v1/staff/payouts/counts',
    'GET /v1/staff/payouts/{payoutId}',
    'POST /v1/staff/payouts/{payoutId}/hold',
  },
  'refunds': {
    'GET /v1/staff/refunds',
    'GET /v1/staff/refunds/counts',
    'GET /v1/staff/refunds/{refundId}',
  },
  'verifications': {
    'GET /v1/staff/verifications',
    'GET /v1/staff/verifications/counts',
  },
};

/// Every button of the S23 screens and sheets below: a new one must be added
/// here, by someone who read what the phone may not do.
const _buttons = {
  // S23.06
  'Nhận xử lý',
  'Lưu ghi chú',
  'Đóng hội thoại',
  'Để sau',
  // S23.05
  'Xem 5 tin trước và sau',
  'Bỏ qua',
  'Bỏ qua báo cáo',
  'Xử lý vi phạm',
  'Gỡ nội dung',
  'Gỡ và khoá 7 ngày',
  'Gỡ và khoá 30 ngày',
  'Huỷ',
  // S23.01
  'Trao đổi',
  'Xin thêm bằng chứng',
  // S23.07
  'Duyệt',
  'Cần bổ sung',
  'Từ chối',
  'Gửi',
  // S23.02
  'Tạm giữ',
};

/// Every address under `/internal/staff`, and some that do not exist.
final _links = [
  staffHomePath,
  for (final queue in StaffQueue.values) ...[
    '$staffHomePath/${queue.name}',
    '$staffHomePath/${queue.name}/x1',
  ],
  '$staffHomePath/payouts?tab=on_hold',
  '$staffWaitPath?from=%2Finternal%2Fstaff%2Finbox',
];

/// The declared operation a request is, or the request itself when there is
/// none.
String _operationOf(String call) {
  final [method, path] = call.split(' ');
  // Fixed paths first: `/disputes/counts` is not a dispute.
  for (final literal in [true, false]) {
    for (final (m, template) in staffOperations) {
      if (m != method || template.contains('{') == literal) continue;
      final pattern = template
          .split('/')
          .map((s) => s.startsWith('{') ? '[^/]+' : RegExp.escape(s))
          .join('/');
      if (RegExp('^$pattern\$').hasMatch(path)) return '$m $template';
    }
  }
  return call;
}

/// The app root as `main.dart` builds it.
class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) => MyApp(
    router: ref.watch(routerProvider),
    theme: buildLightTheme(),
    darkTheme: buildDarkTheme(),
  );
}

void main() {
  final staffScreen = find.byType(StaffScaffold);
  final entry = find.byKey(const Key('open-staff-home'));

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await FakeStaffWorld.settle(tester);
  }

  group('a staff role', () {
    late FakeStaffWorld w;
    late StaffDesks desks;
    late GoRouter router;
    late Set<String> seenButtons;

    String at() =>
        router.routerDelegate.currentConfiguration.last.matchedLocation;

    /// Taps, and notes the buttons on screen before and after.
    Future<void> press(WidgetTester tester, Finder finder) async {
      void look() => seenButtons.addAll(
        tester
            .widgetList<AppButton>(find.byType(AppButton))
            .map((b) => b.label),
      );
      look();
      await tap(tester, finder);
      expect(tester.takeException(), isNull);
      look();
    }

    Finder button(String label) => find.widgetWithText(AppButton, label).last;
    Finder tab(String label) => find.descendant(
      of: find.byWidgetPredicate((x) => x is SegmentedTabs),
      matching: find.textContaining(label),
    );

    Future<void> reason(WidgetTester tester) async {
      await tester.enterText(find.byType(TextField).last, 'Đã kiểm tra kỹ.');
      await tester.pump();
    }

    Future<void> inbox(WidgetTester tester) async {
      await press(tester, tab('Của tôi'));
      await press(tester, tab('Đã đóng'));
      await press(tester, tab('Chờ trả lời'));
      await press(tester, find.byKey(const Key('staff-thread-t1')));
      await press(tester, button('Nhận xử lý'));
      await tester.enterText(
        find.byKey(const Key('staff-reply-field')),
        'Được, còn 3 ngày.',
      );
      await tester.pump();
      await press(tester, find.byKey(const Key('staff-reply-send')));
      final more = find.byKey(const Key('staff-thread-more'));
      await press(tester, more);
      await press(tester, find.textContaining('Ghi chú nội bộ').last);
      await tester.enterText(
        find.byKey(const Key('staff-note-field')),
        'Đã hẹn lại',
      );
      await tester.pump();
      await press(tester, button('Lưu ghi chú'));
      Navigator.of(tester.element(find.byKey(const Key('staff-note-field'))))
          .pop();
      await FakeStaffWorld.settle(tester);
      await press(tester, more);
      await press(tester, find.text('Đóng hội thoại').last);
      await reason(tester);
      await press(tester, find.byKey(const Key('staff-close-confirm')));
    }

    Future<void> reports(WidgetTester tester) async {
      await press(tester, tab('Đã xử lý'));
      await press(tester, tab('Đang mở'));
      await press(tester, find.byKey(const ValueKey(StaffDesks.reportKey)));
      await press(tester, find.byKey(const Key('report-context')));
      await press(tester, find.byKey(const Key('report-act')));
      await press(tester, find.byKey(const Key('report-action-takedownD30')));
      await reason(tester);
      await press(tester, find.byKey(const Key('report-act-go')));
      // The next open report took its place.
      await press(tester, find.byKey(const Key('report-dismiss')));
      await reason(tester);
      await press(tester, find.byKey(const Key('report-act-go')));
    }

    Future<void> disputes(WidgetTester tester) async {
      await press(tester, tab('Đã xử lý'));
      await press(tester, tab('Đang mở'));
      await press(
        tester,
        find.byKey(const Key('staff-dispute-${StaffDesks.disputeId}')),
      );
      await press(tester, find.byKey(const Key('staff-evidence-0')));
      await press(tester, find.byKey(const Key('staff-file-close')));
    }

    Future<void> awards(WidgetTester tester) async {
      await press(tester, find.byKey(const Key('staff-award-file-0')));
      await press(tester, find.byKey(const Key('staff-file-close')));
      await press(tester, button('Duyệt'));
      await press(tester, button('Từ chối'));
      await reason(tester);
      await press(tester, find.byKey(const Key('staff-award-note-send')));
    }

    Future<void> payouts(WidgetTester tester) async {
      await press(tester, tab('Lỗi'));
      await press(tester, tab('Chờ duyệt'));
      await press(tester, find.byKey(const Key('staff-payout-p1')));
      await press(tester, find.byKey(const Key('staff-hold')));
      await reason(tester);
      await press(tester, find.byKey(const Key('hold-confirm')));
    }

    Future<void> refunds(WidgetTester tester) async {
      await press(tester, tab('Chờ lâu'));
      await press(tester, tab('Lỗi'));
      await press(tester, find.byKey(const Key('staff-refund-r1')));
    }

    Future<void> verifications(WidgetTester tester) async {
      await press(tester, tab('Doanh nghiệp'));
      await press(tester, tab('Danh tính'));
      // Text only: nobody's papers open.
      await press(tester, find.byKey(const Key('staff-verification-v1')));
      expect(at(), '$staffHomePath/verifications');
    }

    final walks = <String, Future<void> Function(WidgetTester)>{
      'inbox': inbox,
      'reports': reports,
      'disputes': disputes,
      'awards': awards,
      'payouts': payouts,
      'refunds': refunds,
      'verifications': verifications,
    };

    /// S23.09, then everything there is to do in each of its queues.
    Future<void> walk(WidgetTester tester, String role) async {
      tester.view.physicalSize = const Size(420, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      w = FakeStaffWorld(role: role);
      desks = StaffDesks(w);
      seenButtons = {};
      router = await pumpStaffApp(tester, w, staffHomePath);
      expect(tester.takeException(), isNull);
      // The server sent the cards of every queue.
      expect({
        for (final queue in walks.keys)
          if (find.byKey(Key('staff-queue-$queue')).evaluate().isNotEmpty)
            queue,
      }, _queuesOf[role]);
      for (final queue in _queuesOf[role]!) {
        await press(tester, find.byKey(Key('staff-queue-$queue')));
        expect(at(), '$staffHomePath/$queue');
        await walks[queue]!(tester);
        router.go(staffHomePath);
        await FakeStaffWorld.settle(tester);
      }
    }

    for (final MapEntry(key: role, value: queues) in _queuesOf.entries) {
      testWidgets('$role asks only for its own queues', (tester) async {
        await walk(tester, role);
        final allowed = {
          _roleCall,
          ..._everyRole,
          for (final queue in queues) ..._callsOf[queue]!,
        };
        // Exactly: a walk that stopped early would prove nothing.
        expect(w.api.calls.map(_operationOf).toSet(), allowed);
        expect(
          _buttons.containsAll(seenButtons),
          isTrue,
          reason: '$seenButtons',
        );

        // The inbox of sales is the help conversations only.
        final lists = [
          for (final r in w.api.requests)
            if (r.url.path == StaffPaths.supportThreads) r.url.queryParameters,
        ];
        expect(
          lists.every((q) => (q['kind'] == 'help') == (role == 'sales')),
          isTrue,
        );
      });

      testWidgets('$role: links to other queues lead to S23.09 without a '
          'request', (tester) async {
        w = FakeStaffWorld(role: role);
        StaffDesks(w);
        router = await pumpStaffApp(tester, w, staffHomePath);
        for (final queue in walks.keys.toSet().difference(queues)) {
          for (final path in ['/$queue', '/$queue/x1']) {
            // Nobody's verification has a page, for any role.
            if (path == '/verifications/x1') continue;
            for (final pushed in [false, true]) {
              final before = [...w.api.calls];
              pushed
                  ? router.push<void>('$staffHomePath$path').ignore()
                  : router.go('$staffHomePath$path');
              await FakeStaffWorld.settle(tester);
              expect(at(), staffHomePath, reason: path);
              expect(
                w.api.calls.skip(before.length).where((c) => c.contains(queue)),
                isEmpty,
                reason: path,
              );
            }
          }
        }
        expect(
          w.api.calls.toSet().difference({_roleCall, ..._everyRole}),
          isEmpty,
        );
      });
    }

    test('the tables above are the 30 agreed operations', () {
      expect(staffOperations, hasLength(30));
      expect(
        {..._everyRole, for (final calls in _callsOf.values) ...calls},
        {
          for (final (method, path) in staffOperations)
            // Declared for a badge that no screen shows.
            if (path != StaffPaths.awardCounts) '$method $path',
        },
      );
    });

    testWidgets('nothing on the phone pays out, refunds, decides a dispute, '
        'revokes an award, bans for good or opens identity papers', (
      tester,
    ) async {
      await walk(tester, 'admin');
      // All that an admin, who may do the most, could change.
      expect(
        {
          for (final c in w.api.calls)
            if (!c.startsWith('GET ')) _operationOf(c),
        },
        {
          'POST /v1/staff/support/threads/{id}/assign',
          'POST /v1/staff/support/threads/{id}/reply',
          'POST /v1/staff/support/threads/{id}/notes',
          'POST /v1/staff/support/threads/{id}/close',
          'POST /v1/staff/reports/{targetKey}/decide',
          'POST /v1/staff/awards/{awardId}/review',
          'POST /v1/staff/payouts/{payoutId}/hold',
          'POST /v1/staff/platform/file-urls',
        },
      );
      expect(w.api.calls.where((c) => c.contains('/verifications/v')), isEmpty);

      // The writes that stay can only say this much.
      Iterable<Map<String, dynamic>> bodies(String end) => [
        for (final r in w.api.requests)
          if (r.method == 'POST' && r.url.path.endsWith(end))
            jsonDecode(r.body) as Map<String, dynamic>,
      ];
      expect(
        [
          for (final b in bodies('/decide'))
            (b['action'], b['suspend']?['level']),
        ],
        [('takedown', 'd30'), ('dismiss', null)],
      );
      expect({for (final a in ReportAction.values) ?a.lockDays}, {7, 30});
      expect(
        [for (final b in bodies('/review')) b['action']],
        ['approve', 'reject'],
      );
      expect(
        {for (final a in StaffAwardAction.values) a.code},
        {'approve', 'needs_info', 'reject'},
      );
      expect(
        {for (final b in bodies('/file-urls')) b['kind']},
        {'dispute_evidence', 'award_proof'},
      );
      expect(
        {for (final k in StaffFileKind.values) k.code},
        {'dispute_evidence', 'award_proof'},
      );
      expect(bodies('/hold').single.keys, ['reason']);
      expect(desks.awards.awards[StaffDesks.awardId]!['status'], 'approved');
    });
  });

  group('in the whole app', () {
    late DiscoveryWorld app;
    late FakeStaffWorld staff;
    late ProviderContainer container;

    bool isAlive(ProviderListenable<bool> exists) => container.read(exists);

    Future<void> start(
      WidgetTester tester, {
      required String? role,
      UserRole userRole = UserRole.customer,
      bool signedIn = true,
    }) async {
      app = DiscoveryWorld(role: userRole, clock: () => staff.now);
      await app.init();
      staff = FakeStaffWorld(role: role, uid: app.uid);
      StaffDesks(staff);
      if (!signedIn) await app.auth.signOut();
      // Disposed with the tree, so the 12-hour timer ends with the test.
      await tester.pumpWidget(
        ProviderScope(
          retry: (_, _) => null,
          overrides: [
            ...app.overrides,
            apiClientProvider.overrideWithValue(staff.api.api()),
            realtimeChannelProvider.overrideWithValue(FakeRealtimeChannel()),
            secureScreenProvider.overrideWithValue(staff.shield),
          ],
          child: const _Root(),
        ),
      );
      container = ProviderScope.containerOf(tester.element(find.byType(_Root)));
      await FakeStaffWorld.settle(tester);
    }

    GoRouter router() => container.read(routerProvider);
    String at() =>
        router().routerDelegate.currentConfiguration.last.matchedLocation;

    /// Registers another account; it is signed in at once.
    Future<AuthUser> signInOther(WidgetTester tester) async {
      final users = container.read(userRepositoryProvider);
      final other = await app.auth.registerWithEmail(
        'b@b.vn',
        'password1',
        'Bình',
      );
      await users.ensureProfile(other);
      await users.setRole(other.uid, UserRole.customer);
      await FakeStaffWorld.settle(tester);
      return other;
    }

    void expectNothingInternal(String when) {
      expect(staffScreen, findsNothing, reason: when);
      expect(entry, findsNothing, reason: when);
      expect(find.text('Việc nội bộ'), findsNothing, reason: when);
      expect(find.text('Nội bộ'), findsNothing, reason: when);
      expect(find.byKey(const Key('staff-locked')), findsNothing, reason: when);
      expect(staff.staffCalls, isEmpty, reason: when);
    }

    for (final (who, userRole, signedIn) in [
      ('a customer', UserRole.customer, true),
      ('a photographer', UserRole.photographer, true),
      ('a visitor who is not signed in', UserRole.customer, false),
    ]) {
      testWidgets('$who sees no entry and makes no staff request', (
        tester,
      ) async {
        await start(tester, role: null, userRole: userRole, signedIn: signedIn);
        expectNothingInternal('app open');

        router().go(AppTab.profile.path);
        await FakeStaffWorld.settle(tester);
        expectNothingInternal('Hồ sơ');
        // The role was asked for and answered: the row is not just late.
        expect(staff.api.calls.contains(_roleCall), signedIn);
        expect(
          find.byType(ProfileTab),
          signedIn ? findsOneWidget : findsNothing,
        );

        for (final link in _links) {
          for (final pushed in [false, true]) {
            router().go(AppTab.home.path);
            await FakeStaffWorld.settle(tester);
            pushed ? router().push<void>(link).ignore() : router().go(link);
            // Not even for one frame.
            for (var i = 0; i < 8; i++) {
              await tester.pump(const Duration(milliseconds: 100));
              expectNothingInternal(link);
            }
            if (signedIn && !link.contains('verifications/')) {
              expect(at(), AppTab.profile.path, reason: link);
            }
            if (!signedIn) {
              expect(find.byType(LoginScreen), findsOneWidget, reason: link);
            }
            // GoRouter reports an address without a page by itself.
            if (link.contains('verifications/')) tester.takeException();
            expect(tester.takeException(), isNull, reason: link);
          }
        }
      });
    }

    group('leaving an open thread', () {
      const draft = 'Bản nháp cho khách';
      const path = '$staffHomePath/inbox/${StaffDesks.helpThread}';
      const sensitive = [
        StaffDesks.customer,
        StaffDesks.question,
        StaffDesks.internalNote,
        draft,
      ];
      late StaffThreadKey key;
      late StaffInboxKey inboxKey;
      late Set<String> keysBefore;

      /// The inbox, then the thread with a half-written reply.
      Future<void> open(WidgetTester tester) async {
        await start(tester, role: 'support');
        // What the app itself stores by being open, before any S23 screen.
        router().go(AppTab.profile.path);
        await FakeStaffWorld.settle(tester);
        keysBefore = app.prefs.getKeys();
        await tap(tester, entry);
        await tap(tester, find.byKey(const Key('staff-queue-inbox')));
        await tap(tester, find.byKey(const Key('staff-thread-t1')));
        await tap(tester, find.text('Nhận xử lý'));
        await tester.enterText(
          find.byKey(const Key('staff-reply-field')),
          draft,
        );
        await tester.pump();
        key = (uid: app.uid, threadId: StaffDesks.helpThread);
        inboxKey = (uid: app.uid, helpOnly: false);
        expect(find.byType(StaffThreadScreen), findsOneWidget);
        expect(find.text(StaffDesks.question), findsOneWidget);
        expect(isAlive(staffThreadProvider(key).exists), isTrue);
        expect(isAlive(staffInboxProvider(inboxKey).exists), isTrue);
        expect(staff.shield.holders, greaterThan(0));
      }

      void expectNothingLeft() {
        for (final text in sensitive) {
          expect(
            find.textContaining(text, skipOffstage: false),
            findsNothing,
            reason: text,
          );
        }
        expect(isAlive(staffThreadProvider(key).exists), isFalse);
        expect(isAlive(staffInboxProvider(inboxKey).exists), isFalse);
        // Only the role answer of the S29 collector may be new.
        expect(
          app.prefs
              .getKeys()
              .difference(keysBefore)
              .where((k) => !k.startsWith('viewpoints.')),
          isEmpty,
        );
        for (final k in app.prefs.getKeys()) {
          for (final text in sensitive) {
            expect('${app.prefs.get(k)}', isNot(contains(text)), reason: k);
          }
        }
      }

      for (final sheet in [false, true]) {
        testWidgets('a sign-out closes it${sheet ? ' and the notes' : ''} '
            'and keeps nothing', (tester) async {
          await open(tester);
          if (sheet) {
            await tap(tester, find.byKey(const Key('staff-thread-more')));
            await tap(tester, find.textContaining('Ghi chú nội bộ').last);
            expect(find.text(StaffDesks.internalNote), findsOneWidget);
          }
          await app.auth.signOut();
          await FakeStaffWorld.settle(tester);
          expect(find.byType(StaffThreadScreen), findsNothing);
          expect(find.byKey(const Key('staff-notes')), findsNothing);
          expect(staffScreen, findsNothing);
          expect(staff.shield.holders, 0);
          expectNothingLeft();

          // No timer goes on asking.
          final calls = staff.staffCalls.length;
          await staff.pass(tester, const Duration(minutes: 2));
          expect(staff.staffCalls, hasLength(calls));
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('at 12 hours the inbox under it goes too', (tester) async {
        await open(tester);
        await staff.pass(tester, const Duration(hours: 12));
        expect(find.byKey(const Key('staff-locked')), findsOneWidget);
        expectNothingLeft();
        expect(tester.takeException(), isNull);
      });

      testWidgets('a customer signs in instead: Hồ sơ, no staff request', (
        tester,
      ) async {
        await open(tester);
        staff.role = null;
        final calls = staff.staffCalls.length;
        await signInOther(tester);
        await staff.pass(tester, const Duration(minutes: 2));
        expect(staffScreen, findsNothing);
        expect(staff.shield.holders, 0);
        expect(staff.staffCalls, hasLength(calls));
        router().go(AppTab.profile.path);
        await FakeStaffWorld.settle(tester);
        expect(find.byType(ProfileTab), findsOneWidget);
        expect(entry, findsNothing);
        expectNothingLeft();
        expect(tester.takeException(), isNull);
      });

      testWidgets('a colleague signs in instead: neither the draft nor the '
          'state of the first one', (tester) async {
        await open(tester);
        staff.api.routes['GET /v1/staff/me'] = (_) => (
          200,
          {
            'uid': 'fake-2',
            'displayName': 'Bình',
            'role': 'support',
            'authTime': staff.signedInAt.toIso8601String(),
          },
        );
        final other = await signInOther(tester);
        expect(other.uid, 'fake-2');
        expect(isAlive(staffThreadProvider(key).exists), isFalse);
        expect(isAlive(staffInboxProvider(inboxKey).exists), isFalse);
        expect(find.textContaining(draft, skipOffstage: false), findsNothing);

        router().go(path);
        await FakeStaffWorld.settle(tester);
        expect(
          isAlive(
            staffThreadProvider((
              uid: other.uid,
              threadId: StaffDesks.helpThread,
            )).exists,
          ),
          isTrue,
        );
        // The first one still holds it: read only.
        expect(find.byKey(const Key('staff-reply-field')), findsNothing);
        expect(find.textContaining(draft, skipOffstage: false), findsNothing);
        expect(tester.takeException(), isNull);
      });
    });
  });
}
