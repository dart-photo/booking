// lib/features/staff/verifications/staff_verifications_screen.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/content/provider_type.dart';
import 'package:photobooking/data/staff/staff_providers.dart';
import 'package:photobooking/data/staff/staff_verification.dart';
import 'package:photobooking/features/staff/widgets/overdue_label.dart';
import 'package:photobooking/features/staff/widgets/staff_queue_view.dart';
import 'package:photobooking/features/staff/widgets/staff_row.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// S23.04 "Xác minh": who waits and the warnings. A row opens nothing: papers
/// are only read on the dashboard.
class StaffVerificationsScreen extends ConsumerStatefulWidget {
  const StaffVerificationsScreen({super.key});

  @override
  ConsumerState<StaffVerificationsScreen> createState() =>
      _StaffVerificationsScreenState();
}

class _StaffVerificationsScreenState
    extends ConsumerState<StaffVerificationsScreen> {
  StaffVerificationTab _tab = StaffVerificationTab.identity;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final uid = ref.watch(authStateProvider).value?.uid;
    if (uid == null) return const SizedBox.shrink();
    final feed = staffVerificationFeedProvider((uid: uid, tab: _tab));
    final counts = ref.watch(staffVerificationCountsProvider(uid)).value;
    return StaffQueueView<StaffVerificationTab, StaffVerification>(
      code: ScreenCodes.staffVerifications,
      title: l.s23_queueVerifications,
      tabs: {
        StaffVerificationTab.identity: l.s2304_tabIdentity,
        StaffVerificationTab.business: l.s2304_tabBusiness,
      },
      tab: _tab,
      countOf: (tab) => counts?.of(tab),
      onTab: (tab) => setState(() => _tab = tab),
      feed: ref.watch(feed),
      onRefresh: () {
        ref.invalidate(staffVerificationCountsProvider(uid));
        ref.invalidate(feed);
        return ref.read(feed.future);
      },
      onMore: () => unawaited(ref.read(feed.notifier).loadMore()),
      emptyTitle: switch (_tab) {
        StaffVerificationTab.identity => l.s2304_emptyIdentity,
        StaffVerificationTab.business => l.s2304_emptyBusiness,
      },
      dashboardBody: l.s2304_dashboard,
      row: (context, item) => StaffRow(
        key: Key('staff-verification-${item.id}'),
        icon: AppIcons.profile,
        alert: item.late || item.duplicate,
        title: item.displayName ?? l.s2304_noName,
        lines: [
          [
            _typeName(l, item.providerType),
            ?item.city,
            l.s2304_attempt(item.attempt),
          ].join(' · '),
          if (item.duplicate) l.s2304_duplicate,
        ],
        trailing: switch (item.submittedAt) {
          // The server knows how late it is, whatever the phone's clock says.
          _ when item.late => OverdueBox(l.s2304_late(item.lateHours)),
          final since? => OverdueLabel(since: since, lateAfter: null),
          null => null,
        },
      ),
    );
  }
}

String _typeName(AppLocalizations l, ProviderType type) => switch (type) {
  ProviderType.individual => l.setupTypeIndividual,
  ProviderType.artist => l.settingsProviderArtist,
  ProviderType.studio => l.setupTypeStudio,
};
