// S09.04 (#436): "Đăng nhập Web / Desktop". After `/scan` reads a dashboard
// login QR: the desktop's browser, masked IP and time, a phishing warning,
// three numbers to pick from, "Xác nhận đăng nhập" and "Không phải tôi". The
// phone never sees the desktop's claim secret; a wrong number rejects the
// sign-in at once.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/qr_login/qr_login.dart';
import 'package:photobooking/features/web_login/web_login_controller.dart';
import 'package:photobooking/l10n/app_localizations.dart';

/// How the sheet was left.
enum _Exit { approved, rejected }

/// Opens S09.04 for [payload]. True once the sign-in is approved (the caller
/// closes `/scan`); false when the user rejected it or closed the sheet.
Future<bool> showWebLoginSheet(
  BuildContext context,
  QrLoginPayload payload,
) async {
  final messenger = ScaffoldMessenger.maybeOf(context);
  final l = context.l10n;
  final exit = await showAppSheet<_Exit>(
    context,
    builder: (_) => ScreenCode(
      ScreenCodes.webLogin,
      child: WebLoginSheet(payload: payload),
    ),
  );
  switch (exit) {
    case _Exit.approved:
      messenger?.showSnackBar(SnackBar(content: Text(l.webLoginDone)));
      return true;
    case _Exit.rejected:
      messenger?.showSnackBar(SnackBar(content: Text(l.webLoginRejected)));
      return false;
    case null:
      return false;
  }
}

/// The message of a failed step.
String webLoginErrorText(QrLoginErrorCode code, AppLocalizations l) =>
    switch (code) {
      QrLoginErrorCode.notAllowed => l.webLoginErrNotAllowed,
      QrLoginErrorCode.expired ||
      QrLoginErrorCode.notFound => l.webLoginErrExpired,
      QrLoginErrorCode.used => l.webLoginErrUsed,
      QrLoginErrorCode.mismatch => l.webLoginErrMismatch,
      QrLoginErrorCode.unauthenticated => l.webLoginErrSignInAgain,
      QrLoginErrorCode.network => l.webLoginErrOffline,
      QrLoginErrorCode.unknown => l.webLoginErrFailed,
    };

class WebLoginSheet extends ConsumerWidget {
  const WebLoginSheet({super.key, required this.payload});

  final QrLoginPayload payload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = webLoginControllerProvider(payload);
    ref.listen(provider.select((s) => s.phase), (_, phase) {
      if (phase == WebLoginPhase.done) {
        Navigator.of(context).pop(_Exit.approved);
      } else if (phase == WebLoginPhase.rejected) {
        Navigator.of(context).pop(_Exit.rejected);
      }
    });
    final s = ref.watch(provider);
    final controller = ref.read(provider.notifier);
    final l = context.l10n;
    final theme = Theme.of(context);

    final body = switch (s.phase) {
      WebLoginPhase.loading => [
        AppSkeleton.group(
          child: AppSkeleton.card(
            key: const Key('web-login-loading'),
            height: 72,
          ),
        ),
      ],
      WebLoginPhase.failed => _failed(context, s, controller),
      _ => _ready(context, s, controller),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpace.s4,
        0,
        AppSpace.s4,
        AppSpace.s4,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                l.webLoginTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: AppSpace.s3),
            ...body,
          ],
        ),
      ),
    );
  }

  List<Widget> _failed(
    BuildContext context,
    WebLoginState s,
    WebLoginController controller,
  ) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final code = s.error ?? QrLoginErrorCode.unknown;
    final offlineScan = code == QrLoginErrorCode.network && s.preview == null;
    return [
      Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(
              AppIcons.error,
              size: AppIconSize.md,
              color: dark ? AppColorsDark.destructive : AppColors.destructive,
            ),
            const SizedBox(width: AppSpace.s2),
            Expanded(
              child: Text(
                webLoginErrorText(code, l),
                key: const Key('web-login-error'),
                style: theme.textTheme.bodyMedium,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: AppSpace.s4),
      if (offlineScan) ...[
        AppButton.outline(
          l.retry,
          key: const Key('web-login-retry'),
          onPressed: controller.retry,
        ),
        const SizedBox(height: AppSpace.s2),
      ],
      AppButton.text(
        l.webLoginClose,
        key: const Key('web-login-close'),
        onPressed: () => Navigator.of(context).pop(),
      ),
    ];
  }

  List<Widget> _ready(
    BuildContext context,
    WebLoginState s,
    WebLoginController controller,
  ) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final secondary = dark
        ? AppColorsDark.foregroundSecondary
        : AppColors.foregroundSecondary;
    final preview = s.preview!;
    final submitting = s.phase == WebLoginPhase.submitting;
    final ready = s.phase == WebLoginPhase.ready;
    final detail = [
      if (preview.ipHint != null) l.webLoginIp(preview.ipHint!),
      l.webLoginAt(formatHm(toVn(preview.createdAt))),
    ].join(' · ');

    return [
      GlassCard(
        key: const Key('web-login-device'),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpace.s4,
            vertical: AppSpace.s3,
          ),
          child: Row(
            children: [
              const AppIcon(AppIcons.computer, size: AppIconSize.md),
              const SizedBox(width: AppSpace.s3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      preview.deviceLabel ?? l.webLoginDeviceUnknown,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppSpace.s1),
                    Text(
                      detail,
                      key: const Key('web-login-detail'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: secondary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: AppSpace.s3),
      DecoratedBox(
        key: const Key('web-login-warning'),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: dark ? AppColorsDark.warning : AppColors.warning,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(
                AppIcons.warning,
                size: AppIconSize.sm,
                color: dark ? AppColorsDark.warning : AppColors.warning,
              ),
              const SizedBox(width: AppSpace.s2),
              Expanded(
                child: Text(
                  l.webLoginWarning,
                  style: theme.textTheme.bodySmall,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: AppSpace.s4),
      Text(
        l.webLoginPickNumber,
        style: theme.textTheme.bodySmall?.copyWith(color: secondary),
      ),
      const SizedBox(height: AppSpace.s2),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: AppSpace.s3,
        children: [
          for (final code in preview.matchChoices)
            AppChip(
              key: Key('web-login-choice-$code'),
              label: code,
              semanticsLabel: code,
              kind: AppChipKind.context,
              selected: s.picked == code,
              enabled: ready,
              onChanged: (_) => controller.pick(code),
            ),
        ],
      ),
      if (s.error == QrLoginErrorCode.network) ...[
        const SizedBox(height: AppSpace.s2),
        Text(
          l.webLoginErrOffline,
          key: const Key('web-login-offline'),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: secondary),
        ),
      ],
      const SizedBox(height: AppSpace.s4),
      AppButton.primary(
        l.webLoginConfirm,
        key: const Key('web-login-confirm'),
        loading: submitting,
        onPressed: s.canConfirm ? controller.confirm : null,
      ),
      const SizedBox(height: AppSpace.s2),
      AppButton.text(
        l.webLoginNotMe,
        key: const Key('web-login-not-me'),
        onPressed: submitting ? null : controller.notMe,
      ),
    ];
  }
}
