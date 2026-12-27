// lib/features/staff/staff_lock_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/features/account/widgets/reauth_sheet.dart';
import 'package:photobooking/features/staff/staff_scaffold.dart';

/// S23.09-locked: nothing internal is read until the user signs in again with
/// their second factor. Without one there is no button, only where to set it
/// up.
class StaffLockScreen extends ConsumerStatefulWidget {
  const StaffLockScreen({super.key, required this.enrolOnWeb});

  final bool enrolOnWeb;

  @override
  ConsumerState<StaffLockScreen> createState() => _StaffLockScreenState();
}

class _StaffLockScreenState extends ConsumerState<StaffLockScreen> {
  bool _busy = false;

  /// Closing the sheet stays here. After a sign-in the server is asked again
  /// and `StaffGate` shows the screen the user was going to.
  Future<void> _authenticate() async {
    final done = await showReauthSheet(context);
    if (!done || !mounted) return;
    setState(() => _busy = true);
    await refreshBackOfficeAccess(ref);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return ScreenCode(
      ScreenCodes.staffHome,
      label: 'locked',
      child: StaffScaffold(
        key: const Key('staff-locked'),
        title: l.s2309_title,
        body: _busy
            ? const Center(child: SignatureLoader())
            : EmptyState(
                illustration: Container(
                  width: AppSpace.s12 * 2,
                  height: AppSpace.s12 * 2,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondary,
                    shape: BoxShape.circle,
                  ),
                  child: AppIcon(
                    AppIcons.shieldLock,
                    size: AppSpace.s10,
                    color: theme.colorScheme.onSecondary,
                  ),
                ),
                title: l.s2309_lockTitle,
                body: l.s2309_lockBody,
                note: widget.enrolOnWeb ? l.s2309_lockEnrol : null,
                actionLabel: widget.enrolOnWeb ? null : l.s2309_lockGo,
                onAction: () => unawaited(_authenticate()),
              ),
      ),
    );
  }
}
