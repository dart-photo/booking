// lib/features/staff/widgets/staff_scaffold.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/app/tabs.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/staff_error.dart';

/// The frame of every S23 screen in the app: back, title and the "Nội bộ"
/// mark (mock `.vint`). It holds [SecureScreen] while it exists, and deals in
/// one place with the failures that are not about the item on screen.
class StaffScaffold extends ConsumerStatefulWidget {
  const StaffScaffold({
    super.key,
    required this.code,
    this.codeLabel,
    required this.title,
    this.error,
    this.action,
    required this.body,
    this.footer,
  });

  /// One of [ScreenCodes], with [codeLabel] for a state of the screen.
  final String code;
  final String? codeLabel;
  final String title;

  /// The last failed load or action of the screen, null once one succeeds.
  /// Each new one goes through [handleStaffFailure]; offline shows the
  /// banner. A caller that already did that for an action passes it here only
  /// when it was offline.
  final Object? error;

  /// Stands in for the "Nội bộ" mark, as the menu of S23.06-chat does in the
  /// mock.
  final Widget? action;
  final Widget body;

  /// The buttons that stay under [body]; a SnackBar shows above them.
  final Widget? footer;

  @override
  ConsumerState<StaffScaffold> createState() => _StaffScaffoldState();
}

class _StaffScaffoldState extends ConsumerState<StaffScaffold> {
  late final SecureScreen _secureScreen;

  @override
  void initState() {
    super.initState();
    _secureScreen = ref.read(secureScreenProvider);
    unawaited(_secureScreen.acquire());
    _route(widget.error);
  }

  @override
  void didUpdateWidget(StaffScaffold old) {
    super.didUpdateWidget(old);
    if (!identical(widget.error, old.error)) _route(widget.error);
  }

  @override
  void dispose() {
    unawaited(_secureScreen.release());
    super.dispose();
  }

  void _route(Object? error) {
    if (error == null) return;
    // It changes providers, which a build may not do.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(handleStaffFailure(ref, error));
    });
  }

  void _back(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppTab.profile.path);

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final error = widget.error;
    final offline =
        error != null && staffFailureOf(error) == StaffFailure.offline;
    final scaffold = Scaffold(
      bottomNavigationBar: widget.footer,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.s2,
                vertical: AppSpace.s1,
              ),
              child: Row(
                children: [
                  IconButton(
                    key: const Key('staff-back'),
                    tooltip: l.s2909_back,
                    onPressed: () => _back(context),
                    icon: const AppIcon(AppIcons.back),
                  ),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        widget.title,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                  ),
                  widget.action ??
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpace.s3,
                            vertical: AppSpace.s1,
                          ),
                          child: Text(
                            l.s2907_internal,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: theme.colorScheme.onPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                  const SizedBox(width: AppSpace.s2),
                ],
              ),
            ),
            if (offline)
              Semantics(
                liveRegion: true,
                child: OfflineBanner(message: l.s23_offline),
              ),
            Expanded(child: widget.body),
          ],
        ),
      ),
    );
    return ScreenCode(widget.code, label: widget.codeLabel, child: scaffold);
  }
}

/// What an `AsyncView` in a [StaffScaffold] shows of [value]: once there is
/// data, being offline is the banner's to say, not a SnackBar's as well.
AsyncValue<T> quietOffline<T>(AsyncValue<T> value) =>
    value.hasValue &&
        value.hasError &&
        staffFailureOf(value.error!) == StaffFailure.offline
    ? AsyncData(value.requireValue)
    : value;

/// Stands in for a queue or item screen until its own task builds it.
class StaffPlaceholderScreen extends StatelessWidget {
  const StaffPlaceholderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return StaffScaffold(
      code: ScreenCodes.staffHome,
      codeLabel: 'soon',
      title: l.s2309_title,
      body: EmptyState(title: l.s2309_soonTitle, body: l.s2309_soonBody),
    );
  }
}
