// lib/features/auth/totp_sheet.dart
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_error.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/features/auth/auth_controller.dart';

/// Asks for the 6-digit code of the authenticator app and finishes the
/// sign-in (or re-authentication) held by [challenge]. True once
/// [SecondFactorChallenge.verify] succeeded; false when the sheet is closed.
Future<bool> showTotpSheet(
  BuildContext context,
  SecondFactorChallenge challenge,
) async {
  final done = await showAppSheet<bool>(
    context,
    enableDrag: false,
    builder: (_) => _TotpBody(challenge: challenge),
  );
  return done ?? false;
}

class _TotpBody extends StatefulWidget {
  const _TotpBody({required this.challenge});
  final SecondFactorChallenge challenge;

  @override
  State<_TotpBody> createState() => _TotpBodyState();
}

class _TotpBodyState extends State<_TotpBody> {
  final _code = TextEditingController();
  bool _busy = false;
  AuthError? _error;

  @override
  void initState() {
    super.initState();
    _code.addListener(() {
      if (_error != null && !_busy) setState(() => _error = null);
    });
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _code.text;
    if (_busy || code.length != otpCodeLength) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.challenge.verify(code);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      _code.clear();
      setState(() {
        _busy = false;
        _error = mapAuthException(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final error = _error;
    return PopScope(
      canPop: !_busy,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpace.s5,
          0,
          AppSpace.s5,
          AppSpace.s4 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(l.totpTitle, style: theme.textTheme.titleLarge),
            ),
            const SizedBox(height: AppSpace.s2),
            Text(l.totpBody, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpace.s4),
            OtpCodeField(
              key: const Key('totp-code'),
              controller: _code,
              errorText: error == null ? null : authErrorMessage(error, l),
              enabled: !_busy,
              onCompleted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpace.s4),
            ListenableBuilder(
              listenable: _code,
              builder: (context, _) => AppButton.primary(
                l.totpConfirm,
                key: const Key('totp-confirm'),
                loading: _busy,
                onPressed: _code.text.length == otpCodeLength && !_busy
                    ? _submit
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
