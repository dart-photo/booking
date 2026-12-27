/// Build-time app settings shared by every feature.
library;

const String _supportEmailRaw = String.fromEnvironment('SUPPORT_EMAIL');

/// The support address shown on platform-hosted events (S11.02), on S21.02
/// final rejections and revocations, and in help, until the support inbox
/// (S23.06) exists (owner decision O2). Build config, set later by the owner:
/// `--dart-define=SUPPORT_EMAIL=...`. Unset (empty) hides the line.
const String? supportEmail = _supportEmailRaw == '' ? null : _supportEmailRaw;

const String _privacyPolicyUrlRaw = String.fromEnvironment(
  'PRIVACY_POLICY_URL',
);

/// The published privacy policy, linked from the walk consent screen (S29.07).
/// Build config, set by the owner once it is published:
/// `--dart-define=PRIVACY_POLICY_URL=https://...`. Unset (empty) hides the
/// link; set it before `spotWalks` is switched on.
const String? privacyPolicyUrl = _privacyPolicyUrlRaw == ''
    ? null
    : _privacyPolicyUrlRaw;

/// `mailto:` for [email]; null while it is unset.
Uri? supportEmailUri([String? email = supportEmail]) =>
    email == null ? null : Uri(scheme: 'mailto', path: email);
