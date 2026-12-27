// lib/features/staff/staff_entry_row.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/staff/back_office_access.dart';
import 'package:photobooking/features/staff/staff_gate.dart';

/// Whether Hồ sơ shows [StaffEntryRow]: one of the four back-office roles,
/// locked or not. Unknown (loading, out of reach) counts as no.
final staffEntryVisibleProvider = Provider.autoDispose<bool>(
  (ref) => switch (backOfficeAccessFor(
    ref.watch(backOfficeAccessProvider),
    ref.watch(authStateProvider).value?.uid,
  )) {
    BackOfficeOpen() || BackOfficeLocked() => true,
    BackOfficeNone() || BackOfficeUnavailable() || null => false,
  },
);

/// Hồ sơ row "Việc nội bộ" → S23.09. It shows no numbers, so opening Hồ sơ
/// asks no staff queue.
class StaffEntryRow extends ConsumerWidget {
  const StaffEntryRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(staffEntryVisibleProvider)) return const SizedBox.shrink();
    void open() => context.push(staffHomePath);
    final title = context.l10n.s2309_title;
    return GlassCard(
      highlight: false,
      child: Semantics(
        button: true,
        label: title,
        excludeSemantics: true,
        onTap: open,
        child: InkWell(
          key: const Key('open-staff-home'),
          borderRadius: BorderRadius.circular(AppRadius.lg),
          onTap: open,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSpace.s12),
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: Row(
                children: [
                  const AppIcon(AppIcons.supportAgent),
                  const SizedBox(width: AppSpace.s3),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const AppIcon(AppIcons.chevron),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
