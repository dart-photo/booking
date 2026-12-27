// lib/features/spot_walks/walk_consent_sheet.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/contact/contact_providers.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';

enum WalkConsentAnswer {
  granted,
  denied,

  /// Left without choosing: nothing is stored, so the user is asked again.
  dismissed,
}

/// The published privacy policy; null hides its link.
final privacyPolicyUrlProvider = Provider<String?>((_) => privacyPolicyUrl);

/// Asks whether the maps may keep the walks the user makes (S29.07-consent)
/// and stores what they choose. Shows nothing, and answers
/// [WalkConsentAnswer.dismissed], when nobody is signed in or the server does
/// not offer walks.
///
/// Before navigating, call it only while [walkConsentProvider] is
/// [WalkConsent.unknown], ahead of the location permission dialog. Both
/// buttons go on to the guiding; [WalkConsentAnswer.dismissed] starts nothing,
/// so the next try asks again. The switch in S22.03 calls it each time.
Future<WalkConsentAnswer> askWalkConsent(
  BuildContext context,
  WidgetRef ref,
) async {
  final auth = ref.read(authRepositoryProvider);
  final uid = auth.currentUser?.uid;
  if (uid == null || !ref.read(spotWalksEnabledProvider)) {
    return WalkConsentAnswer.dismissed;
  }
  // Read before the wait: the screen asking may be gone after it.
  final consent = ref.read(walkConsentProvider(uid).notifier);
  final granted = await Navigator.of(context, rootNavigator: true).push<bool>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const _WalkConsentScreen(),
    ),
  );
  // An answer is only that of the account that was asked.
  if (granted == null || auth.currentUser?.uid != uid) {
    return WalkConsentAnswer.dismissed;
  }
  await consent.set(granted);
  return granted ? WalkConsentAnswer.granted : WalkConsentAnswer.denied;
}

/// Pops true or false for the two buttons, null for Back.
class _WalkConsentScreen extends ConsumerWidget {
  const _WalkConsentScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final policy = ref.watch(privacyPolicyUrlProvider);
    final what = l.s2907_consentWhat;
    final body = l.s2907_consentBody(what).split(what);

    return ScreenCode(
      ScreenCodes.viewpointMap,
      child: AuroraBackground(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            leading: IconButton(
              tooltip: l.s2907_consentBack,
              icon: const AppIcon(AppIcons.back),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.s4,
              0,
              AppSpace.s4,
              AppSpace.s4,
            ),
            children: [
              Semantics(
                header: true,
                child: Text(
                  l.s2907_consentTitle,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: AppSpace.s3),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: body.first),
                    TextSpan(
                      text: what,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    TextSpan(text: body.last),
                  ],
                ),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpace.s4),
              _Point(AppIcons.device, l.s2907_consentOnPhone),
              _Point(AppIcons.visibilityOff, l.s2907_consentWhen),
              _Point(AppIcons.lock, l.s2907_consentSent),
              _Point(AppIcons.toggleOff, l.s2907_consentOff),
              if (policy != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    link: true,
                    child: TextButton(
                      key: const Key('walk-consent-policy'),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(AppSpace.s12, AppSpace.s12),
                      ),
                      onPressed: () => _openPolicy(context, ref, policy),
                      child: Text(l.s2907_consentPolicy),
                    ),
                  ),
                ),
            ],
          ),
          // Two buttons of one kind and size, neither chosen beforehand: this
          // screen has no primary action on purpose.
          bottomNavigationBar: AppFooterBar(
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: AppButton.outline(
                      l.s2907_consentNo,
                      key: const Key('walk-consent-no'),
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ),
                  const SizedBox(width: AppSpace.s2),
                  Expanded(
                    child: AppButton.outline(
                      l.s2907_consentYes,
                      key: const Key('walk-consent-yes'),
                      onPressed: () => Navigator.of(context).pop(true),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPolicy(
    BuildContext context,
    WidgetRef ref,
    String url,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final failed = context.l10n.s2907_consentPolicyError;
    var opened = false;
    try {
      opened = await ref.read(externalLauncherProvider).open(Uri.parse(url));
    } on Object {
      opened = false;
    }
    if (!opened) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }
}

class _Point extends StatelessWidget {
  const _Point(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpace.s3),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppIcon(icon, size: 20, color: context.mutedForeground),
        const SizedBox(width: AppSpace.s3),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
        ),
      ],
    ),
  );
}
