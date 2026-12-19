// lib/features/viewpoints/internal/internal_entry.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';
import 'package:photobooking/features/account/widgets/reauth_sheet.dart';

/// S29.02 "+ Thêm" next to the viewpoints title: only for a collector.
/// Reads nothing but [viewpointsEnabledProvider] while that is off.
class InternalAddButton extends ConsumerWidget {
  const InternalAddButton({super.key, required this.spotId});

  final String spotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(viewpointsEnabledProvider)) return const SizedBox.shrink();
    if (ref.watch(staffAccessProvider).value?.isCollector != true) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return GestureDetector(
      key: const Key('vp-add'),
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push(
        '/internal/viewpoints/new?spot=${Uri.encodeQueryComponent(spotId)}',
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.s2,
          vertical: AppSpace.s1,
        ),
        child: Text(
          context.l10n.s2902_vpAdd,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// A staff call was answered `mfa_required` (or 401 for a revoked staff
/// session): signs in again, takes the TOTP code, asks the server for the
/// role once more and lets the offline queue run. False when the user backed
/// out. Needs the self-hosted backend.
Future<bool> handleMfaRequired(BuildContext context, WidgetRef ref) async {
  final done = await showReauthSheet(context);
  if (!done || !context.mounted) return false;
  await refreshStaffAccess(ref);
  final uid = ref.read(authRepositoryProvider).currentUser?.uid;
  if (uid != null && ref.read(viewpointsEnabledProvider)) {
    unawaited(ref.read(viewpointSyncEngineProvider).resume(uid));
  }
  return true;
}

/// Whether Hồ sơ shows [InternalViewpointsRow]: a collector (or one who must
/// still pass the second factor), or D18, a user who lost the role while
/// items are still queued on the device. Reads nothing internal while the
/// slice is off.
final internalViewpointsRowVisibleProvider = Provider<bool>((ref) {
  if (!ref.watch(viewpointsEnabledProvider)) return false;
  final access = ref.watch(staffAccessProvider).value;
  if (access == null) return false;
  if (access.kind != StaffAccessKind.none) return true;
  final uid = ref.watch(authStateProvider).value?.uid;
  if (uid == null) return false;
  return (ref.watch(queueItemsProvider(uid)).value ?? const []).isNotEmpty;
});

/// Hồ sơ row "Công cụ nội bộ · Chỗ đứng chụp"; hidden for everyone who is not
/// a collector (and for a lost role without anything left on the device).
class InternalViewpointsRow extends ConsumerWidget {
  const InternalViewpointsRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(internalViewpointsRowVisibleProvider)) {
      return const SizedBox.shrink();
    }
    final access = ref.watch(staffAccessProvider).requireValue;
    final l = context.l10n;
    final (String sub, VoidCallback? onTap) = switch (access.kind) {
      StaffAccessKind.staff => (
        l.profileInternalSub,
        () => context.push('/internal/viewpoints'),
      ),
      StaffAccessKind.needsSecondFactor => (
        l.profileInternalNeedsTotp,
        () => unawaited(handleMfaRequired(context, ref)),
      ),
      StaffAccessKind.enrolTotp => (l.profileInternalEnrolTotp, null),
      StaffAccessKind.none => (
        l.profileInternalRevoked,
        () => context.push('/internal/viewpoints'),
      ),
    };
    final theme = Theme.of(context);
    return GlassCard(
      highlight: false,
      child: Semantics(
        button: onTap != null,
        label: '${l.profileInternalViewpoints}. $sub',
        excludeSemantics: true,
        onTap: onTap,
        child: InkWell(
          key: const Key('open-internal-viewpoints'),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpace.s12),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: Row(
                children: [
                  const AppIcon(AppIcons.addLocationAlt),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.profileInternalViewpoints,
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(sub, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                  if (onTap != null) const AppIcon(AppIcons.chevron),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
