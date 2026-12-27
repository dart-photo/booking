// lib/features/staff/widgets/staff_item_view.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/features/staff/widgets/staff_error_text.dart';
import 'package:photobooking/features/staff/widgets/staff_scaffold.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// The frame of one item of a staff queue: loading, gone, offline, pull to
/// refresh. [children] is the page, [footer] its action.
class StaffItemView<T> extends StatelessWidget {
  const StaffItemView({
    super.key,
    required this.code,
    required this.title,
    required this.item,
    required this.onRefresh,
    required this.children,
    this.footer,
  });

  final String code;
  final String title;
  final AsyncValue<T> item;

  /// Throws when the read fails.
  final Future<Object?> Function() onRefresh;
  final List<Widget> Function(BuildContext context, T item) children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final last = item.value;
    return StaffScaffold(
      code: code,
      codeLabel: 'detail',
      title: title,
      error: item.error,
      body: Column(
        children: [
          Expanded(
            child: AsyncView<T>(
              value: last == null ? item : AsyncData(last),
              skeleton: (_) => const _ItemSkeleton(),
              error: (context, error, _) => StaffLoadError(
                error: error,
                onRetry: () => unawaited(staffRefresh(context, onRefresh)),
              ),
              data: (context, item) => RefreshIndicator(
                onRefresh: () => staffRefresh(context, onRefresh),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpace.s4,
                    AppSpace.s2,
                    AppSpace.s4,
                    AppSpace.s6,
                  ),
                  children: [
                    for (final (i, child) in children(
                      context,
                      item,
                    ).indexed) ...[
                      if (i > 0) const SizedBox(height: AppSpace.s4),
                      child,
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (footer case final footer?) AppFooterBar(child: footer),
        ],
      ),
    );
  }
}

/// Who and how much, at the top of an item.
class StaffItemHeading extends StatelessWidget {
  const StaffItemHeading({super.key, required this.name, required this.amount});

  final String name;
  final int amount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: theme.textTheme.titleMedium),
          Text(formatMoney(amount), style: theme.textTheme.headlineSmall),
        ],
      ),
    );
  }
}

/// "14:05 27/12" in Vietnam.
String staffDateTime(AppLocalizations l, DateTime instant) {
  final vn = toVn(instant);
  return l.s23_dateTime(formatHm(vn), formatDayMonth(vn));
}

/// "Vietcombank •••• 6789"; null without an account.
String? staffAccountText(AppLocalizations l, String? bank, String? last4) {
  final parts = [?bank, if (last4 != null) l.payoutAccountMasked(last4)];
  return parts.isEmpty ? null : parts.join(' ');
}

/// What a failure code of the gateway means. The codes are open-ended: one
/// this app does not know is a plain refusal, with the code next to it.
String staffGatewayFailureText(AppLocalizations l, String code) =>
    switch (code) {
      'account_rejected' || 'unsupported_bank' => l.s2302_failureBank,
      'no_destination' => l.s2303_noDestination,
      _ => l.s2302_failureGateway,
    };

class _ItemSkeleton extends StatelessWidget {
  const _ItemSkeleton();

  @override
  Widget build(BuildContext context) => AppSkeleton.group(
    child: AppSkeletonScope(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpace.s4),
        children: [
          AppSkeleton.line(widthFactor: 0.4),
          const SizedBox(height: AppSpace.s2),
          AppSkeleton.line(widthFactor: 0.6),
          const SizedBox(height: AppSpace.s4),
          for (var i = 0; i < 4; i++) ...[
            AppSkeleton.line(widthFactor: 1),
            const SizedBox(height: AppSpace.s4),
          ],
        ],
      ),
    ),
  );
}
