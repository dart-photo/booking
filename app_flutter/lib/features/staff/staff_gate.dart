// lib/features/staff/staff_gate.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/features/staff/staff_lock_screen.dart';

/// S23.09, the root of the in-app back office.
const staffHomePath = '/internal/staff';

/// While the access is loading, or the server cannot be reached.
const staffWaitPath = '/internal/staff-wait';

/// [from] when it is a location inside the back office, else null (the wait
/// route never sends anyone elsewhere).
String? staffReturnPath(String? from) {
  final uri = from == null ? null : Uri.tryParse(from);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  return uri.path == staffHomePath || uri.path.startsWith('$staffHomePath/')
      ? uri.toString()
      : null;
}

/// Wraps every `/internal/staff` screen. The route guard runs on navigation,
/// but go_router does not ask it again for a pushed page, so the page itself
/// follows the access: [builder] runs only while it is open, and a screen
/// that locks is removed at once with the sheets above it. So is one under
/// another page, and one of an account that is no longer signed in.
class StaffGate extends ConsumerStatefulWidget {
  const StaffGate({super.key, this.queue, required this.builder});

  /// Null for S23.09, which every back-office role may open.
  final StaffQueue? queue;
  final WidgetBuilder builder;

  @override
  ConsumerState<StaffGate> createState() => _StaffGateState();
}

class _StaffGateState extends ConsumerState<StaffGate> {
  bool _wasOpen = false;

  void _afterFrame(VoidCallback action) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) action();
      });

  Widget _leaveTo(String path) {
    // Under another page: that one stays until the user comes back here.
    if (TickerMode.valuesOf(context).enabled) {
      _afterFrame(() => context.go(path));
    }
    return const Scaffold(body: SizedBox.shrink());
  }

  @override
  Widget build(BuildContext context) {
    // Not `watch`, which Riverpod pauses under another page: what is there
    // would keep the last user's data until it shows again.
    void rebuild() => setState(() {});
    ref
      ..listen(backOfficeAccessProvider, (_, _) => rebuild())
      ..listen(authStateProvider, (_, _) => rebuild());
    final access = backOfficeAccessFor(
      ref.read(backOfficeAccessProvider),
      ref.read(authStateProvider).value?.uid,
    );
    final open = access is BackOfficeOpen;
    if (_wasOpen && !open) {
      // Sheets and dialogs are not pages: they would outlive the screen.
      _afterFrame(
        () => Navigator.of(context).popUntil((r) => r.settings is Page),
      );
    }
    _wasOpen = open;
    return switch (access) {
      null => const StaffWaitView(),
      BackOfficeUnavailable() => const StaffWaitView(offline: true),
      BackOfficeNone() => _leaveTo(AppTab.profile.path),
      BackOfficeLocked(:final enrolOnWeb) => StaffLockScreen(
        enrolOnWeb: enrolOnWeb,
      ),
      BackOfficeOpen(:final role) =>
        widget.queue == null || staffQueuesOf(role).contains(widget.queue)
            ? KeyedSubtree(
                key: ValueKey(access.uid),
                child: widget.builder(context),
              )
            : _leaveTo(staffHomePath),
    };
  }
}

/// [staffWaitPath]. The router leaves it by itself when the access arrives,
/// except when it was pushed; then it replaces itself with [from].
class StaffWaitScreen extends ConsumerWidget {
  const StaffWaitScreen({super.key, required this.from});

  final String? from;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = backOfficeAccessFor(
      ref.watch(backOfficeAccessProvider),
      ref.watch(authStateProvider).value?.uid,
    );
    final offline = access is BackOfficeUnavailable;
    if (access != null && !offline) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        final pages = GoRouter.of(context)
            .routerDelegate
            .currentConfiguration
            .matches;
        if (pages.isEmpty || pages.last is! ImperativeRouteMatch) return;
        context.pushReplacement(staffReturnPath(from) ?? AppTab.profile.path);
      });
    }
    return StaffWaitView(offline: offline);
  }
}

/// Says nothing about the back office: a customer may land here while their
/// role loads.
class StaffWaitView extends ConsumerStatefulWidget {
  const StaffWaitView({super.key, this.offline = false});

  final bool offline;

  @override
  ConsumerState<StaffWaitView> createState() => _StaffWaitViewState();
}

class _StaffWaitViewState extends ConsumerState<StaffWaitView> {
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    await refreshBackOfficeAccess(ref);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const Key('staff-wait'),
    appBar: AppBar(),
    body: Center(
      child: widget.offline && !_busy
          ? ErrorState(
              message: errorMessage(
                const ApiException(0, ApiException.network),
                context.l10n,
              ),
              onRetry: () => unawaited(_retry()),
            )
          : const SignatureLoader(),
    ),
  );
}
