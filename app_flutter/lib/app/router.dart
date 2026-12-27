import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/data/account/account_providers.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/instant/instant_providers.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/data/staff/staff_payout.dart';
import 'package:photobooking/data/user/user_profile.dart';
import 'package:photobooking/data/verification/verification.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/account/delete_account_screen.dart';
import 'package:photobooking/features/account/privacy_screen.dart';
import 'package:photobooking/features/account/restore_account_screen.dart';
import 'package:photobooking/features/addons/addons_screen.dart';
import 'package:photobooking/features/partner/partner_links_screen.dart';
import 'package:photobooking/features/partner/partner_profile_screen.dart';
import 'package:photobooking/features/day_pricing/day_pricing_screen.dart';
import 'package:photobooking/features/day_pricing/price_rules_screen.dart';
import 'package:photobooking/features/packages/my_packages_screen.dart';
import 'package:photobooking/features/packages/package_edit_screen.dart';
import 'package:photobooking/features/album/album_detail_screen.dart';
import 'package:photobooking/features/album/my_albums_screen.dart';
import 'package:photobooking/features/awards/my_awards_screen.dart';
import 'package:photobooking/features/badges/badges_screen.dart';
import 'package:photobooking/features/auth/login_screen.dart';
import 'package:photobooking/features/auth/register_screen.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';
import 'package:photobooking/features/booking/booking_detail_screen.dart';
import 'package:photobooking/features/booking/booking_flow_state.dart';
import 'package:photobooking/features/booking/booking_sheet_page.dart';
import 'package:photobooking/features/payment/pay_subject.dart';
import 'package:photobooking/features/payment/payment_screen.dart';
import 'package:photobooking/features/calendar/my_calendar_screen.dart';
import 'package:photobooking/features/chat/chat_list_screen.dart';
import 'package:photobooking/features/chat/chat_screen.dart';
import 'package:photobooking/features/chat/inquiry_entry.dart';
import 'package:photobooking/features/contact/add_phone_screen.dart';
import 'package:photobooking/features/earnings/earnings_screen.dart';
import 'package:photobooking/features/money/normalisation_screen.dart';
import 'package:photobooking/features/earnings/payout_account_screen.dart';
import 'package:photobooking/features/event_create/create_event_screen.dart';
import 'package:photobooking/features/entry/entry_buy_screen.dart';
import 'package:photobooking/features/event_manage/manage_event_screen.dart';
import 'package:photobooking/features/event_chat/event_chat_screen.dart';
import 'package:photobooking/features/event_manage/my_events_screen.dart';
import 'package:photobooking/features/events/event_screen.dart';
import 'package:photobooking/features/events/event_share_composer.dart';
import 'package:photobooking/features/events/events_list_screen.dart';
import 'package:photobooking/features/jobs/job_post_screen.dart';
import 'package:photobooking/features/jobs/job_screen.dart';
import 'package:photobooking/features/jobs/quote_checkout_screen.dart';
import 'package:photobooking/features/jobs/quote_detail_screen.dart';
import 'package:photobooking/features/jobs/quotes_screen.dart';
import 'package:photobooking/features/explore/explore_screen.dart';
import 'package:photobooking/features/explore/search/explore_search_screen.dart';
import 'package:photobooking/features/disputes/dispute_detail_screen.dart';
import 'package:photobooking/features/help/help_screen.dart';
import 'package:photobooking/features/help/support_chat_screen.dart';
import 'package:photobooking/features/home/home_screen.dart';
import 'package:photobooking/features/instant/instant_flow_screen.dart';
import 'package:photobooking/features/instant/instant_payment.dart';
import 'package:photobooking/features/instant/instant_request_screen.dart';
import 'package:photobooking/features/instant/meet_screen.dart';
import 'package:photobooking/features/instant_work/instant_job_screen.dart';
import 'package:photobooking/features/instant_work/live_shutter_screen.dart';
import 'package:photobooking/features/instant_work/offer_screen.dart';
import 'package:photobooking/features/notifications/notification_settings_screen.dart';
import 'package:photobooking/features/notifications/notifications_screen.dart';
import 'package:photobooking/features/onboarding/role_screen.dart';
import 'package:photobooking/features/organizer/entry_tickets_edit_screen.dart';
import 'package:photobooking/features/organizer/gate_staff_screen.dart';
import 'package:photobooking/features/organizer/managed_spot_screen.dart';
import 'package:photobooking/features/organizer/organizer_apply_screen.dart';
import 'package:photobooking/features/organizer/organizer_routes.dart';
import 'package:photobooking/features/organizer/spot_claim_screen.dart';
import 'package:photobooking/features/onboarding/session_error_screen.dart';
import 'package:photobooking/features/onboarding/splash_screen.dart';
import 'package:photobooking/features/payments/payment_history_screen.dart';
import 'package:photobooking/features/photo/photo_detail_screen.dart';
import 'package:photobooking/features/photographer_profile/photographer_profile_screen.dart';
import 'package:photobooking/features/photographer_profile/profile_section.dart';
import 'package:photobooking/features/photographer_setup/contact_setup_screen.dart';
import 'package:photobooking/features/photographer_setup/setup_draft_store.dart';
import 'package:photobooking/features/photographer_setup/setup_intro_screen.dart';
import 'package:photobooking/features/photographer_setup/setup_packages_screen.dart';
import 'package:photobooking/features/saved/followers_screen.dart';
import 'package:photobooking/features/scan/scan_screen.dart';
import 'package:photobooking/features/saved/following_screen.dart';
import 'package:photobooking/features/saved/saved_screen.dart';
import 'package:photobooking/features/profile/profile_tab.dart';
import 'package:photobooking/features/collab/collab_screen.dart';
import 'package:photobooking/features/recruit/recruit_detail_screen.dart';
import 'package:photobooking/features/recruit/recruit_edit_screen.dart';
import 'package:photobooking/features/recruit/recruit_list_screen.dart';
import 'package:photobooking/features/recruit/studio_recruit_screen.dart';
import 'package:photobooking/features/safety/blocked_users_screen.dart';
import 'package:photobooking/features/safety/my_violations_screen.dart';
import 'package:photobooking/features/settings/edit_profile_screen.dart';
import 'package:photobooking/features/settings/settings_screen.dart';
import 'package:photobooking/features/shell/placeholder_tabs.dart';
import 'package:photobooking/features/shell/tab_shell.dart';
import 'package:photobooking/features/skills/skills_screen.dart';
import 'package:photobooking/features/studio/my_studio_screen.dart';
import 'package:photobooking/features/studio/studio_members_screen.dart';
import 'package:photobooking/features/spot_walks/my_spot_walks_screen.dart';
import 'package:photobooking/features/spot_walks/walk_review_screen.dart';
import 'package:photobooking/features/spots/checkin_timeline_screen.dart';
import 'package:photobooking/features/spots/my_spot_schedules_screen.dart';
import 'package:photobooking/features/spots/spot_screen.dart';
import 'package:photobooking/features/spots/spot_schedule_edit_screen.dart';
import 'package:photobooking/features/spots/spots_screen.dart';
import 'package:photobooking/features/staff/awards/staff_award_review_screen.dart';
import 'package:photobooking/features/staff/disputes/staff_dispute_screen.dart';
import 'package:photobooking/features/staff/disputes/staff_disputes_screen.dart';
import 'package:photobooking/features/staff/inbox/staff_inbox_screen.dart';
import 'package:photobooking/features/staff/inbox/staff_thread_screen.dart';
import 'package:photobooking/features/staff/payouts/staff_payout_screen.dart';
import 'package:photobooking/features/staff/payouts/staff_payouts_screen.dart';
import 'package:photobooking/features/staff/refunds/staff_refund_screen.dart';
import 'package:photobooking/features/staff/refunds/staff_refunds_screen.dart';
import 'package:photobooking/features/staff/reports/staff_report_screen.dart';
import 'package:photobooking/features/staff/reports/staff_reports_screen.dart';
import 'package:photobooking/features/staff/staff_gate.dart';
import 'package:photobooking/features/staff/staff_home_screen.dart';
import 'package:photobooking/features/staff/verifications/staff_verifications_screen.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';
import 'package:photobooking/features/viewpoints/internal/capture_controller.dart';
import 'package:photobooking/features/viewpoints/internal/capture_screen.dart';
import 'package:photobooking/features/viewpoints/internal/my_viewpoints_screen.dart';
import 'package:photobooking/features/viewpoints/internal/review_screen.dart';
import 'package:photobooking/features/viewpoints/viewpoint_map_screen.dart';
import 'package:photobooking/features/viewpoints/viewpoint_route_screen.dart';
import 'package:photobooking/features/verification/verify_business_screen.dart';
import 'package:photobooking/features/verification/verify_fee_screen.dart';
import 'package:photobooking/features/verification/verify_identity_screen.dart';
import 'package:photobooking/features/verification/verify_phone_screen.dart';
import 'package:photobooking/features/verification/verify_rules_screen.dart';
import 'package:photobooking/features/verification/verify_start_screen.dart';

const _authRoutes = {'/login', '/register'};
const _onboardingRoute = '/onboarding/role';
const _splashRoute = '/splash';
const _sessionErrorRoute = '/session-error';
const _restoreAccountRoute = '/account/restore';
const _nonResumable = {
  ..._authRoutes,
  _onboardingRoute,
  _splashRoute,
  _sessionErrorRoute,
  _restoreAccountRoute,
};

/// Whether [path] is a screen of the session (splash, sign-in, role, …), which
/// the redirect leaves by itself: a page pushed on top of it goes away too.
bool isSessionPath(String path) => _nonResumable.contains(path);

String _toSplash(String location) =>
    '$_splashRoute?from=${Uri.encodeComponent(location)}';

/// Pure redirect rule; see router_test.dart.
///
/// While the session is still being restored (auth or profile loading) the app
/// parks on /splash and remembers where it was going in `from`, so a signed-in
/// user never sees the login form and deep links survive a cold start.
String? computeRedirect({
  bool authLoading = false,
  required bool signedIn,
  required bool profileLoaded,
  bool profileError = false,
  required bool needsRole,
  bool isAccountLocked = false,
  required String location,
  String? from,
  String? target,
}) {
  // Where the splash returns to: the whole URI, query included, so a
  // cold-start deep link like `/collab?offer=…` keeps its parameters.
  final resume = target ?? location;
  final onAuth = _authRoutes.contains(location);
  if (authLoading) return location == _splashRoute ? null : _toSplash(resume);
  if (!signedIn) {
    if (location == _splashRoute) return '/login';
    return onAuth ? null : '/login';
  }
  if (profileError) {
    return location == _sessionErrorRoute ? null : _sessionErrorRoute;
  }
  if (!profileLoaded) {
    return location == _splashRoute ? null : _toSplash(resume);
  }
  if (isAccountLocked) {
    return location == _restoreAccountRoute ? null : _restoreAccountRoute;
  }
  if (location == _restoreAccountRoute) {
    return AppTab.home.path;
  }
  if (needsRole) return location == _onboardingRoute ? null : _onboardingRoute;
  if (location == _splashRoute) {
    // A malformed `from` (hand-typed `/splash?from=::`) goes home; parsing
    // must not throw inside the top-level redirect.
    final fromPath = from == null ? null : Uri.tryParse(from)?.path;
    return (fromPath == null || _nonResumable.contains(fromPath))
        ? AppTab.home.path
        : from;
  }
  if (_nonResumable.contains(location)) return AppTab.home.path;
  return null;
}

/// S06.04 and S08.01 are for photographers only (spec screens/README.md "Vai trò").
String? photographerOnlyRedirect(UserRole? role) =>
    role == UserRole.photographer ? null : AppTab.home.path;

/// S27.04 and S27.05 belong to a studio: anyone not in photographer mode
/// goes to S27.01 (which shows them only the R3 note); the screens send a
/// photographer who is not a studio there too once its facts load.
String? studioRecruitRedirect(UserRole? role) =>
    role == UserRole.photographer ? null : '/recruit';

/// S13 Chụp ngay is for customers, and only while it is on (Decision 9, 14).
/// A role not known yet (profile loading) does not redirect: a cold-start
/// deep link or push keeps its destination (the app-level redirect parks it
/// on /splash until the profile is there).
String? instantCustomerRedirect({required bool enabled, UserRole? role}) =>
    !enabled || role == UserRole.photographer ? AppTab.home.path : null;

/// S29.07 exists only while the viewpoints slice is on; otherwise the spot
/// page.
String? viewpointMapRedirect({required bool enabled, required String spotId}) =>
    enabled ? null : '/spots/${Uri.encodeComponent(spotId)}';

/// S29.08-route needs the slice on and a `?vp=`; without one it falls back to
/// the map (a bare link), without the slice to the spot page.
String? viewpointRouteRedirect({
  required bool enabled,
  required String spotId,
  String? vp,
}) {
  if (!enabled) return '/spots/${Uri.encodeComponent(spotId)}';
  return vp == null || vp.isEmpty
      ? '/spots/${Uri.encodeComponent(spotId)}/map'
      : null;
}

/// Items of the signed-in user still queued on this device (D18); false
/// while the slice is off or the queue has not been read yet.
bool hasLocalViewpointQueue(Ref ref) {
  if (!ref.read(viewpointsEnabledProvider)) return false;
  final uid = ref.read(authStateProvider).value?.uid;
  if (uid == null) return false;
  return (ref.read(queueItemsProvider(uid)).value ?? const []).isNotEmpty;
}

/// While the staff role is loading, `/internal/*` shows a wait screen at this
/// path instead of the real screen (a customer must never build it).
const internalWaitPath = '/internal/wait';

/// The guard of every `/internal/viewpoints*` route: the wait screen while
/// the staff role is unknown, then [internalRedirect].
String? internalGuard(
  Ref ref,
  GoRouterState state, {
  bool adminOnly = false,
  bool localQueue = false,
}) {
  final access = ref.read(staffAccessProvider);
  if (staffAccessPending(access, ref.read(authStateProvider).value?.uid)) {
    return '$internalWaitPath?from=${Uri.encodeQueryComponent(state.uri.toString())}';
  }
  return internalRedirect(
    access.value ?? const StaffAccess.none(),
    adminOnly: adminOnly,
    localQueue: localQueue ? hasLocalViewpointQueue(ref) : false,
  );
}

/// S29.09 .. S29.11 internal collector (#362): staff only; a customer or an
/// account without the role goes home. S29.10 stays open for a user who lost
/// the role while items are queued on the device (D18). While the role is
/// loading every route waits on [internalWaitPath].
List<RouteBase> internalViewpointRoutes(Ref ref) => [
  GoRoute(
    path: internalWaitPath,
    redirect: (_, state) {
      final access = ref.read(staffAccessProvider);
      if (staffAccessPending(access, ref.read(authStateProvider).value?.uid)) {
        return null;
      }
      final from = state.uri.queryParameters['from'];
      return from != null && from.startsWith('/internal/')
          ? from
          : AppTab.home.path;
    },
    builder: (_, _) => const Scaffold(
      key: Key('internal-wait'),
      body: Center(child: SignatureLoader()),
    ),
  ),
  GoRoute(
    path: '/internal/viewpoints',
    redirect: (_, state) => internalGuard(ref, state, localQueue: true),
    builder: (_, state) => MyViewpointsScreen(
      reviewTab: state.uri.queryParameters['tab'] == 'review',
    ),
    routes: [
      GoRoute(
        path: 'new',
        redirect: (_, state) => internalGuard(ref, state),
        builder: (_, state) {
          final args = CaptureArgs(spotId: state.uri.queryParameters['spot']);
          return CaptureScreen(key: ValueKey(args), args: args);
        },
      ),
      GoRoute(
        path: ':id/edit',
        redirect: (_, state) => internalGuard(ref, state),
        builder: (_, state) {
          final args = CaptureArgs(
            viewpointId: state.pathParameters['id'],
            spotId: state.uri.queryParameters['spot'],
            asReviewer: state.uri.queryParameters['review'] == '1',
          );
          return CaptureScreen(key: ValueKey(args), args: args);
        },
      ),
      GoRoute(
        path: ':id/review',
        redirect: (_, state) => internalGuard(ref, state, adminOnly: true),
        builder: (_, state) =>
            ReviewScreen(startId: state.pathParameters['id']),
      ),
    ],
  ),
];

/// The guard of every `/internal/staff*` route (S23, #444). Anyone without a
/// back-office role goes to Hồ sơ; a role without [queue] goes to S23.09; the
/// answer still loading, or out of reach, waits on [staffWaitPath]. A locked
/// access passes: `StaffGate` shows the lock instead of the screen, so the
/// destination is kept.
String? staffGuard(Ref ref, GoRouterState state, {StaffQueue? queue}) {
  final access = backOfficeAccessFor(
    ref.read(backOfficeAccessProvider),
    ref.read(authStateProvider).value?.uid,
  );
  return switch (access) {
    null || BackOfficeUnavailable() =>
      '$staffWaitPath?from=${Uri.encodeQueryComponent(state.uri.toString())}',
    BackOfficeNone() => AppTab.profile.path,
    BackOfficeLocked() => null,
    BackOfficeOpen(:final role) =>
      queue == null || staffQueuesOf(role).contains(queue)
          ? null
          : staffHomePath,
  };
}

Widget _staffQueueScreen(StaffQueue queue, GoRouterState state) =>
    switch (queue) {
      StaffQueue.inbox => const StaffInboxScreen(),
      StaffQueue.reports => const StaffReportsScreen(),
      StaffQueue.disputes => const StaffDisputesScreen(),
      StaffQueue.awards => const StaffAwardReviewScreen(),
      StaffQueue.payouts => StaffPayoutsScreen(
        tab: StaffPayoutTab.fromCode(state.uri.queryParameters['tab']),
      ),
      StaffQueue.refunds => const StaffRefundsScreen(),
      StaffQueue.verifications => const StaffVerificationsScreen(),
    };

Widget _staffItemScreen(StaffQueue queue, GoRouterState state) => switch (queue) {
  StaffQueue.inbox => StaffThreadScreen(
    threadId: state.pathParameters['id']!,
    draft: switch (state.extra) {
      final String draft => draft,
      _ => null,
    },
  ),
  StaffQueue.payouts => StaffPayoutScreen(id: state.pathParameters['id']!),
  StaffQueue.refunds => StaffRefundScreen(id: state.pathParameters['id']!),
  StaffQueue.reports => StaffReportScreen(
    targetKey: state.pathParameters['id']!,
  ),
  StaffQueue.disputes => StaffDisputeScreen(
    disputeId: state.pathParameters['id']!,
  ),
  _ => const StaffPlaceholderScreen(),
};

/// S23 in the app: `/internal/staff` and one route per [StaffQueue], each
/// with its item page (verification papers are never opened on the phone, so
/// that queue has none). A gate of its own, apart from the S29 one.
List<RouteBase> staffRoutes(Ref ref) => [
  GoRoute(
    path: staffWaitPath,
    redirect: (_, state) {
      final access = backOfficeAccessFor(
        ref.read(backOfficeAccessProvider),
        ref.read(authStateProvider).value?.uid,
      );
      if (access == null || access is BackOfficeUnavailable) return null;
      return staffReturnPath(state.uri.queryParameters['from']) ??
          AppTab.profile.path;
    },
    builder: (_, state) =>
        StaffWaitScreen(from: state.uri.queryParameters['from']),
  ),
  GoRoute(
    path: staffHomePath,
    redirect: (_, state) => staffGuard(ref, state),
    builder: (_, _) => StaffGate(builder: (_) => const StaffHomeScreen()),
    routes: [
      for (final queue in StaffQueue.values)
        GoRoute(
          path: queue.name,
          redirect: (_, state) => staffGuard(ref, state, queue: queue),
          builder: (_, state) => StaffGate(
            queue: queue,
            builder: (_) => _staffQueueScreen(queue, state),
          ),
          routes: [
            if (queue != StaffQueue.verifications)
              GoRoute(
                path: ':id',
                redirect: (_, state) => staffGuard(ref, state, queue: queue),
                builder: (_, state) => StaffGate(
                  queue: queue,
                  builder: (_) => _staffItemScreen(queue, state),
                ),
              ),
          ],
        ),
    ],
  ),
];

/// Rebuilds GoRouter's redirect when auth or profile changes.
class RouterNotifier extends ChangeNotifier {
  RouterNotifier(this.ref) {
    ref.listen(authStateProvider, (_, _) => notifyListeners());
    ref.listen(currentProfileProvider, (_, _) => notifyListeners());
    ref.listen(accountLockProvider, (_, _) => notifyListeners());
    // /internal/* waits for the staff role; redirect again when it arrives.
    ref.listen(staffAccessProvider, (_, _) => notifyListeners());
    ref.listen(backOfficeAccessProvider, (_, _) => notifyListeners());
  }
  final Ref ref;

  String? redirect(BuildContext context, GoRouterState state) {
    final auth = ref.read(authStateProvider);
    final profile = ref.read(currentProfileProvider);
    final lock = ref.read(accountLockProvider);
    final signedIn = auth.value != null;
    final profileError = signedIn && profile.hasError;
    return computeRedirect(
      authLoading: !auth.hasValue,
      signedIn: signedIn,
      profileLoaded:
          !signedIn ||
          (!profile.hasError && profile.hasValue && profile.value != null),
      profileError: profileError,
      needsRole: profile.value?.needsRole ?? false,
      isAccountLocked: lock.value != null,
      location: state.matchedLocation,
      from: state.uri.queryParameters['from'],
      target: state.uri.toString(),
    );
  }
}

final routerProvider = Provider<GoRouter>((ref) {
  final notifier = RouterNotifier(ref);
  ref.onDispose(notifier.dispose);
  String? photographersOnly() =>
      photographerOnlyRedirect(ref.read(currentProfileProvider).value?.role);
  String? instantCustomersOnly() => instantCustomerRedirect(
    enabled: ref.read(instantEnabledProvider),
    role: ref.read(currentProfileProvider).value?.role,
  );
  return GoRouter(
    initialLocation: AppTab.home.path,
    refreshListenable: notifier,
    redirect: notifier.redirect,
    routes: [
      GoRoute(path: _splashRoute, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: _sessionErrorRoute,
        builder: (_, _) => const SessionErrorScreen(),
      ),
      GoRoute(path: '/login', builder: (_, _) => const LoginScreen()),
      GoRoute(path: '/register', builder: (_, _) => const RegisterScreen()),
      GoRoute(path: _onboardingRoute, builder: (_, _) => const RoleScreen()),
      GoRoute(
        path: '/settings',
        builder: (_, _) => const SettingsScreen(),
        routes: [
          GoRoute(
            path: 'profile',
            builder: (_, _) => const EditProfileScreen(),
          ),
          GoRoute(
            path: 'notifications',
            builder: (_, _) => const NotificationSettingsScreen(),
          ),
          GoRoute(
            path: 'blocked',
            builder: (_, _) => const BlockedUsersScreen(),
          ),
          GoRoute(
            path: 'violations',
            builder: (_, _) => const MyViolationsScreen(),
          ),
          GoRoute(
            path: 'privacy',
            builder: (_, _) => const PrivacyScreen(),
          ),
          GoRoute(
            path: 'delete-account',
            builder: (_, _) => const DeleteAccountScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/account/restore',
        builder: (_, _) => const RestoreAccountScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, _) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/profile/phone',
        builder: (_, state) =>
            AddPhoneScreen(returnTo: state.uri.queryParameters['returnTo']),
      ),
      GoRoute(
        path: '/verify/phone',
        builder: (_, state) =>
            VerifyPhoneScreen(returnTo: state.uri.queryParameters['returnTo']),
      ),
      GoRoute(
        path: verifyStartPath,
        builder: (_, _) => const VerifyStartScreen(),
        routes: [
          GoRoute(path: 'rules', builder: (_, _) => const VerifyRulesScreen()),
          GoRoute(
            path: 'fee',
            builder: (_, _) => const VerifyFeeScreen(),
            routes: [
              GoRoute(
                path: 'pay',
                builder: (_, state) => PaymentScreen(
                  subject: const VerificationFeePay(),
                  initial: state.extra as PaymentInstructions?,
                ),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/verify/identity',
        builder: (_, state) => VerifyIdentityScreen(
          method: state.uri.queryParameters['method'] == IdentityMethod.nfc.code
              ? IdentityMethod.nfc
              : IdentityMethod.vneid,
        ),
      ),
      GoRoute(
        path: '/verify/business',
        builder: (_, _) => const VerifyBusinessScreen(),
      ),
      GoRoute(
        path: '/setup',
        redirect: (_, _) {
          final away = photographersOnly();
          if (away != null) {
            return away;
          }
          final uid = ref.read(authRepositoryProvider).currentUser?.uid;
          return setupResumePath(
            uid == null ? 1 : ref.read(setupDraftStoreProvider).step(uid),
          );
        },
      ),
      GoRoute(
        path: '/setup/1',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const SetupIntroScreen(),
      ),
      GoRoute(
        path: '/setup/2',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const SetupPackagesScreen(),
      ),
      GoRoute(
        path: '/work/calendar',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const MyCalendarScreen(),
      ),
      // S13 Chụp ngay (customer): S13.01, then the request's status switch.
      // Flat routes: the request does not stack on the S13.01 form.
      GoRoute(
        path: '/instant',
        redirect: (_, _) => instantCustomersOnly(),
        builder: (_, _) => const InstantRequestScreen(),
      ),
      GoRoute(
        path: '/instant/:id',
        redirect: (_, _) => instantCustomersOnly(),
        builder: (_, state) => InstantFlowScreen(
          requestId: state.pathParameters['id']!,
          justPaid: state.uri.queryParameters[kInstantPaidQuery] == '1',
        ),
      ),
      // S13.09: both sides, each under its own guard.
      GoRoute(
        path: '/instant/:id/meet',
        redirect: (_, _) => instantCustomersOnly(),
        builder: (_, state) => MeetScreen(
          requestId: state.pathParameters['id']!,
          photographer: false,
        ),
      ),
      GoRoute(
        path: '/work/instant/:id/meet',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) => MeetScreen(
          requestId: state.pathParameters['id']!,
          photographer: true,
        ),
      ),
      // #202: the first round's payment on V1's shared S04.04.
      GoRoute(
        path: '/instant/:id/pay',
        redirect: (_, _) => instantCustomersOnly(),
        builder: (_, state) => PaymentScreen(
          subject: InstantPay(state.pathParameters['id']!),
          initial: state.extra as PaymentInstructions?,
        ),
      ),
      GoRoute(
        path: '/work/instant',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const LiveShutterScreen(),
      ),
      GoRoute(
        path: '/work/instant/offer/:offerId',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) =>
            OfferScreen(offerId: state.pathParameters['offerId']!),
      ),
      GoRoute(
        path: '/work/instant/:id',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) =>
            InstantJobScreen(requestId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/work/earnings',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const EarningsScreen(),
        routes: [
          GoRoute(
            path: 'account',
            redirect: (_, _) => photographersOnly(),
            builder: (_, _) => const PayoutAccountScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/setup/3',
        builder: (_, _) => const SkillsScreen(mode: SkillsMode.setup),
      ),
      GoRoute(
        path: '/profile/skills',
        builder: (_, _) => const SkillsScreen(mode: SkillsMode.edit),
      ),
      GoRoute(
        path: '/profile/skills/evidence',
        builder: (_, state) => SkillsScreen(
          mode: SkillsMode.edit,
          openEvidenceFor: state.uri.queryParameters['skill'],
        ),
      ),
      GoRoute(
        path: '/setup/4',
        builder: (_, state) => ContactSetupScreen(
          popOnDone: state.uri.queryParameters['from'] == 'settings',
        ),
      ),
      GoRoute(
        path: '/explore/search',
        builder: (_, _) => const ExploreSearchScreen(),
      ),
      GoRoute(
        path: '/p/:postId',
        builder: (_, state) =>
            PhotoDetailScreen(postId: state.pathParameters['postId']!),
      ),
      GoRoute(
        path: '/spots',
        builder: (_, state) => SpotsScreen(
          area: state.uri.queryParameters['area'],
          view: state.uri.queryParameters['view'],
        ),
      ),
      // S29.15: a walk kept on this phone, before it is sent (`?id=`).
      GoRoute(
        path: '/spots/walk/review',
        builder: (_, state) => WalkReviewScreen(
          clientId: state.uri.queryParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/spots/:spotId',
        builder: (_, state) => SpotScreen(
          spotId: state.pathParameters['spotId']!,
          date: state.uri.queryParameters['date'],
        ),
      ),
      // S29.07: the viewpoints map (`?vp=` opens a viewpoint, `?nav=1` guides
      // to it or to the spot); the spot page while the slice is off.
      GoRoute(
        path: '/spots/:spotId/map',
        redirect: (_, state) => viewpointMapRedirect(
          enabled: ref.read(viewpointsEnabledProvider),
          spotId: state.pathParameters['spotId']!,
        ),
        builder: (_, state) => ViewpointMapScreen(
          spotId: state.pathParameters['spotId']!,
          focusViewpointId: state.uri.queryParameters['vp'],
          navigate: state.uri.queryParameters['nav'] == '1',
        ),
      ),
      ...internalViewpointRoutes(ref),
      ...staffRoutes(ref),
      // S29.08-route: the walking path to one viewpoint (`?vp=`).
      GoRoute(
        path: '/spots/:spotId/map/route',
        redirect: (_, state) => viewpointRouteRedirect(
          enabled: ref.read(viewpointsEnabledProvider),
          spotId: state.pathParameters['spotId']!,
          vp: state.uri.queryParameters['vp'],
        ),
        builder: (_, state) => ViewpointRouteScreen(
          spotId: state.pathParameters['spotId']!,
          viewpointId: state.uri.queryParameters['vp']!,
        ),
      ),
      // S30.05: entry tickets of a spot for one visit day.
      GoRoute(
        path: '/spots/:spotId/tickets',
        builder: (_, state) =>
            EntryBuyScreen(spotId: state.pathParameters['spotId']!),
      ),
      // S30 organizers (#223): open to any signed-in user; the screens and
      // the callables check the organizer document.
      GoRoute(
        path: organizerApplyPath,
        builder: (_, _) => const OrganizerApplyScreen(),
      ),
      GoRoute(
        path: spotClaimPath,
        builder: (_, _) => const SpotClaimScreen(),
      ),
      GoRoute(
        path: '/organizer/spots/:spotId',
        builder: (_, state) =>
            ManagedSpotScreen(spotId: state.pathParameters['spotId']!),
      ),
      GoRoute(
        path: '/organizer/entry/new',
        builder: (_, state) =>
            EntryTicketsEditScreen(spotId: state.uri.queryParameters['spot']),
      ),
      GoRoute(
        path: '/organizer/entry/:eventId/edit',
        builder: (_, state) =>
            EntryTicketsEditScreen(eventId: state.pathParameters['eventId']),
      ),
      GoRoute(
        path: gateStaffPath,
        builder: (_, _) => const GateStaffScreen(),
      ),
      // S30.07: the gate, event managers and the photographer (`?booking=`);
      // the server decides what a scan may change (Decision 9).
      GoRoute(
        path: scanPath,
        builder: (_, state) => ScanScreen(
          bookingId: state.uri.queryParameters['booking'],
          eventId: state.uri.queryParameters['event'],
          webLogin: state.uri.queryParameters['mode'] == scanModeWebLogin,
        ),
      ),
      // S06.06 for an organizer (Task 1b): no photographer-only redirect.
      GoRoute(
        path: organizerPayoutPath,
        builder: (_, _) => const PayoutAccountScreen(),
      ),
      GoRoute(
        path: '/u/:uid/book',
        pageBuilder: (_, state) => BookingSheetPage(
          args: BookingFlowArgs(
            photographerId: state.pathParameters['uid']!,
            serviceId: state.uri.queryParameters['serviceId'],
            day:
                state.uri.queryParameters['day'] ??
                state.uri.queryParameters['date'],
            area: state.uri.queryParameters['area'],
            scheduleId: state.uri.queryParameters['scheduleId'],
            slotOfferId: state.uri.queryParameters['offerId'],
            start: state.uri.queryParameters['start'],
          ),
        ),
      ),
      GoRoute(
        path: '/b/:id/pay',
        builder: (_, state) => PaymentScreen(
          subject: BookingPay(state.pathParameters['id']!),
          initial: state.extra as PaymentInstructions?,
        ),
      ),
      GoRoute(
        path: '/e/:eventId/pay/:regId',
        builder: (_, state) => PaymentScreen(
          subject: TicketPay(
            state.pathParameters['eventId']!,
            state.pathParameters['regId']!,
          ),
          initial: state.extra as PaymentInstructions?,
        ),
      ),
      ...bookingDetailRoutes(),
      GoRoute(path: '/chats', builder: (_, _) => const ChatListScreen()),
      GoRoute(
        path: '/chat/:chatId',
        builder: (_, state) => ChatScreen(
          chatId: state.pathParameters['chatId']!,
          serviceId: state.uri.queryParameters['serviceId'],
          initialReschedule: state.uri.queryParameters['reschedule'] == '1',
        ),
      ),
      GoRoute(
        path: '/u/:uid/ask',
        builder: (_, state) => InquiryEntry(
          photographerId: state.pathParameters['uid']!,
          serviceId: state.uri.queryParameters['serviceId'],
        ),
      ),
      GoRoute(path: '/events', builder: (_, _) => const EventsListScreen()),
      GoRoute(path: '/events/mine', builder: (_, _) => const MyEventsScreen()),
      GoRoute(
        path: '/events/new',
        builder: (_, state) =>
            CreateEventScreen(draftId: state.uri.queryParameters['draft']),
      ),
      GoRoute(
        path: '/events/:eventId/manage',
        builder: (_, state) =>
            ManageEventScreen(eventId: state.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/e/:eventId',
        builder: (_, state) =>
            EventScreen(eventId: state.pathParameters['eventId']!),
        routes: [
          // Back from "add phone": the register sheet opens over S11.02.
          GoRoute(
            path: 'join',
            builder: (_, state) => EventScreen(
              eventId: state.pathParameters['eventId']!,
              openRegister: true,
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/e/:eventId/timeline',
        builder: (_, state) => EventScreen(
          eventId: state.pathParameters['eventId']!,
          initialTab: EventTab.timeline,
          initialReview: state.uri.queryParameters['review'] == '1',
        ),
      ),
      // S11.05 share form and S11.06 group chat.
      GoRoute(
        path: '/e/:eventId/share',
        builder: (_, state) =>
            EventShareComposer(eventId: state.pathParameters['eventId']!),
      ),
      GoRoute(
        path: '/e/:eventId/chat',
        builder: (_, state) =>
            EventChatScreen(eventId: state.pathParameters['eventId']!),
      ),
      // S15 and S16 Job Posts and Quotes (#139).
      // `new` before `:id`.
      GoRoute(
        path: '/jobs/new',
        builder: jobPostPage,
      ),
      GoRoute(
        path: '/jobs/:id',
        builder: (_, state) => JobScreen(
          jobId: state.pathParameters['id']!,
        ),
        routes: [
          GoRoute(
            path: 'quote',
            builder: (_, state) => JobScreen(
              jobId: state.pathParameters['id']!,
              openQuote: true,
            ),
          ),
          GoRoute(
            path: 'applications',
            builder: (_, state) => QuotesScreen(
              jobId: state.pathParameters['id']!,
            ),
            routes: [
              GoRoute(
                path: ':quoteId',
                builder: (_, state) => QuoteDetailScreen(
                  jobId: state.pathParameters['id']!,
                  initialPhotographerId: state.pathParameters['quoteId']!,
                ),
                routes: [
                  GoRoute(
                    path: 'pay',
                    builder: (_, state) => QuoteCheckoutScreen(
                      jobId: state.pathParameters['id']!,
                      photographerId: state.pathParameters['quoteId']!,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(path: '/me/albums', builder: (_, _) => const MyAlbumsScreen()),
      GoRoute(path: '/me/awards', builder: (_, _) => const MyAwardsScreen()),
      // S22.06 (be#67): the data checklist; opened from a refused order
      // (`normalisation_required`).
      GoRoute(
        path: normalisationPath,
        builder: (_, _) => const NormalisationScreen(),
      ),
      // S22.01 (#141): from S09.02 and the `refund_account_needed` notice.
      GoRoute(
        path: '/me/payments',
        builder: (_, _) => const PaymentHistoryScreen(),
      ),
      // S26.03 (individual, NAG) and S26.01 (studio owner); the server refuses
      // the wrong side's calls, the settings rows pick the right screen.
      GoRoute(
        path: '/me/studio',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const MyStudioScreen(),
      ),
      GoRoute(
        path: '/studio/members',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const StudioMembersScreen(),
      ),
      GoRoute(
        path: '/me/addons',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const AddonsScreen(),
      ),
      GoRoute(
        path: '/me/partner',
        builder: (_, _) => const PartnerProfileScreen(),
      ),
      GoRoute(
        path: '/me/partners',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const PartnerLinksScreen(),
      ),
      // S08.08, S08.09 and S08.10 (#316); `new` before `:id`. `?from=setup`
      // is S08.01 step 2, saving returns to it.
      GoRoute(
        path: '/me/packages',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const MyPackagesScreen(),
      ),
      GoRoute(
        path: '/me/packages/new',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) => PackageEditScreen(
          fromSetup: state.uri.queryParameters['from'] == 'setup',
        ),
      ),
      GoRoute(
        path: '/me/packages/:id',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) => PackageEditScreen(
          packageId: state.pathParameters['id'],
          fromSetup: state.uri.queryParameters['from'] == 'setup',
        ),
      ),
      // S08.10 and its list (#316). The old special days route lands on the
      // calendar.
      GoRoute(
        path: '/me/day-pricing',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) => DayPricingScreen(
          serviceId: state.uri.queryParameters['service'],
        ),
      ),
      GoRoute(
        path: '/me/day-pricing/rules',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) => PriceRulesScreen(
          fromCalendar: state.uri.queryParameters['from'] == 'calendar',
        ),
      ),
      GoRoute(
        path: '/me/special-days',
        redirect: (_, _) => photographersOnly() ?? '/me/day-pricing',
      ),
      // S29.03 and S29.04 (#194); `new` before `:scheduleId`.
      GoRoute(
        path: '/me/spot-schedules',
        redirect: (_, _) => photographersOnly(),
        builder: (_, _) => const MySpotSchedulesScreen(),
      ),
      GoRoute(
        path: '/me/spot-schedules/new',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) => SpotScheduleEditScreen(
          spotId: state.uri.queryParameters['spotId'],
        ),
      ),
      GoRoute(
        path: '/me/spot-schedules/:scheduleId',
        redirect: (_, _) => photographersOnly(),
        builder: (_, state) => SpotScheduleEditScreen(
          scheduleId: state.pathParameters['scheduleId'],
        ),
      ),
      GoRoute(
        path: '/me/saved',
        builder: (_, state) => SavedScreen(
          initialTab: state.uri.queryParameters['tab'] == 'photographers'
              ? SavedTab.photographers
              : SavedTab.posts,
        ),
      ),
      GoRoute(
        path: '/me/following',
        builder: (_, _) => const FollowingScreen(),
      ),
      GoRoute(
        path: '/me/followers',
        redirect: (_, _) {
          final role = ref.read(currentProfileProvider).value?.role;
          if (role != UserRole.photographer) {
            return '/profile';
          }
          return null;
        },
        builder: (_, _) => const FollowersScreen(),
      ),
      GoRoute(
        path: '/u/:uid/albums/:albumId',
        builder: (_, state) => AlbumDetailScreen(
          uid: state.pathParameters['uid']!,
          albumId: state.pathParameters['albumId']!,
        ),
      ),
      // S29.16: also while recording is off, so walks left on the phone can
      // still be sent or deleted.
      GoRoute(
        path: '/me/spot-walks',
        builder: (_, _) => const MySpotWalksScreen(),
      ),
      // S29.12 (be#64): my timeline, and another user's when it is public.
      GoRoute(
        path: '/me/checkins',
        builder: (_, _) => const CheckinTimelineScreen(),
      ),
      GoRoute(
        path: '/u/:uid/checkins',
        builder: (_, state) =>
            CheckinTimelineScreen(uid: state.pathParameters['uid']!),
      ),
      GoRoute(
        path: '/u/:uid/badges',
        builder: (_, state) => BadgesScreen(uid: state.pathParameters['uid']!),
      ),
      GoRoute(
        path: '/u/:uid',
        builder: (_, state) => PhotographerProfileScreen(
          uid: state.pathParameters['uid']!,
          initialSection: profileSectionFromQuery(
            state.uri.queryParameters['tab'],
          ),
        ),
      ),
      // S27.01 / S27.02: provider accounts only; the screens query nothing
      // for anyone else (R3).
      GoRoute(
        path: '/recruit',
        builder: (_, state) =>
            RecruitListScreen(studioId: state.uri.queryParameters['studioId']),
      ),
      GoRoute(
        path: '/recruit/:postId',
        builder: (_, state) =>
            RecruitDetailScreen(postId: state.pathParameters['postId']!),
      ),
      // S27.05 (query `post`), S27.04 new and edit: studios only.
      GoRoute(
        path: '/studio/recruit',
        redirect: (_, _) => studioRecruitRedirect(
          ref.read(currentProfileProvider).value?.role,
        ),
        builder: (_, state) =>
            StudioRecruitScreen(postId: state.uri.queryParameters['post']),
      ),
      GoRoute(
        path: '/studio/recruit/new',
        redirect: (_, _) => studioRecruitRedirect(
          ref.read(currentProfileProvider).value?.role,
        ),
        builder: (_, _) => const RecruitEditScreen(),
      ),
      GoRoute(
        path: '/studio/recruit/:postId/edit',
        redirect: (_, _) => studioRecruitRedirect(
          ref.read(currentProfileProvider).value?.role,
        ),
        builder: (_, state) =>
            RecruitEditScreen(postId: state.pathParameters['postId']),
      ),
      // S27.06 (query `offer` opens S27.07): providers only; the screen
      // picks the studio or the photographer view from the account's facts.
      GoRoute(
        path: '/collab',
        redirect: (_, _) => photographerOnlyRedirect(
          ref.read(currentProfileProvider).value?.role,
        ),
        builder: (_, state) =>
            CollabScreen(offerBookingId: state.uri.queryParameters['offer']),
      ),
      // S18.02: outside the tab shell, for the dispute's customer and provider.
      GoRoute(
        path: '/disputes/:id',
        builder: (_, state) =>
            DisputeDetailScreen(disputeId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/help', builder: (_, _) => const HelpScreen()),
      GoRoute(path: '/help/chat', builder: (_, _) => const SupportChatScreen()),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => TabShell(shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppTab.home.path,
                builder: (_, _) => const HomeScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppTab.explore.path,
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppTab.action.path,
                builder: (_, state) => ActionTab(
                  specialty: state.uri.queryParameters['specialty'],
                  style: state.uri.queryParameters['style'],
                  area: state.uri.queryParameters['area'],
                  caption: state.uri.queryParameters['caption'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppTab.bookings.path,
                builder: (_, state) => BookingsTab(
                  tab: state.uri.queryParameters['tab'],
                  highlight: state.uri.queryParameters['highlight'],
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppTab.profile.path,
                builder: (_, _) => const ProfileTab(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});
