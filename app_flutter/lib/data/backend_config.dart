// lib/data/backend_config.dart
import 'package:flutter/foundation.dart';

enum Backend { firebase, selfhosted }

/// Repositories of the first self-hosted slice that can move to the HTTP API
/// one by one (data-model README §6 step 4: "theo từng thực thể").
enum SelfhostedRepo {
  users('users'),
  userContact('userContact'),
  photographerContact('photographerContact'),
  contactLink('contactLink'),
  platform('platform'),
  accounts('accounts'),

  /// #52: posts, likes and saves (later albums, awards, badges, spots, discovery).
  content('content'),

  /// #53: payments, refunds, earnings, payout account and verification.
  money('money'),

  /// #58: chats (S07) and notifications with their prefs (S17); one code per
  /// cluster, so the two always move together.
  chat('chat'),

  /// #54: bookings, add-ons, price rules, availability, passes, studios,
  /// collaborations, recruiting and organizers. Spot schedules stay on
  /// `content` (they belong to the spot repository).
  booking('booking'),

  /// #55: delivery rounds and staged samples, reviews, disputes and support
  /// threads; one code per cluster, so the four always move together.
  /// Its uploads (samples, evidence, review photos) go through the `platform`
  /// uploader: select `delivery,platform` (or leave SELFHOSTED_REPOS empty).
  delivery('delivery'),

  /// #56: events and their registrations, tickets and cover (S11, S12, S30
  /// events at a spot). Covers upload through the `platform` uploader: select
  /// `events,platform` (or leave SELFHOSTED_REPOS empty).
  events('events'),

  /// #61: partner profiles, links, earnings and booking partner lines.
  partner('partner'),

  /// #57: instant booking "Chụp ngay" (S13, S14): requests, offers, presence,
  /// job steps and track, and the job posts "Đăng việc" (S15, S16): jobs and
  /// quotes. One code per cluster. The job references upload through the
  /// `platform` uploader: select `instant,platform` (or leave
  /// SELFHOSTED_REPOS empty).
  instant('instant'),

  /// #362: viewpoints on the spot map (S29) and the staff collector API.
  /// Photos upload through the `platform` file API, so no extra uploader is
  /// selected.
  viewpoints('viewpoints');

  const SelfhostedRepo(this.code);
  final String code;
}

/// Which adapter each port uses. Set at build time:
/// `--dart-define=BACKEND=selfhosted --dart-define=BASE_URL=http://10.0.2.2:8787`
/// and optionally `--dart-define=SELFHOSTED_REPOS=userContact,contactLink`.
class BackendConfig {
  const BackendConfig._(this.backend, this.baseUrl, this.repos);
  const BackendConfig.firebase()
    : this._(Backend.firebase, null, const <SelfhostedRepo>{});

  factory BackendConfig.parse({
    required String backend,
    String baseUrl = '',
    String repos = '',
  }) {
    switch (backend) {
      case 'firebase':
        return const BackendConfig.firebase();
      case 'selfhosted':
        final uri = Uri.tryParse(baseUrl);
        final ok =
            uri != null &&
            (uri.isScheme('http') || uri.isScheme('https')) &&
            uri.host.isNotEmpty;
        if (!ok) {
          throw ArgumentError.value(
            baseUrl,
            'BASE_URL',
            'must be an http(s) URL when BACKEND=selfhosted',
          );
        }
        if (kReleaseMode && !uri.isScheme('https')) {
          throw ArgumentError.value(
            baseUrl,
            'BASE_URL',
            'release builds need https',
          );
        }
        final codes = repos
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toSet();
        final selected = codes.isEmpty
            ? SelfhostedRepo.values.toSet()
            : {
                for (final code in codes)
                  SelfhostedRepo.values.firstWhere(
                    (r) => r.code == code,
                    orElse: () => throw ArgumentError.value(
                      code,
                      'SELFHOSTED_REPOS',
                      'unknown repository',
                    ),
                  ),
              };
        return BackendConfig._(Backend.selfhosted, uri, selected);
      default:
        throw ArgumentError.value(
          backend,
          'BACKEND',
          'must be firebase or selfhosted',
        );
    }
  }

  factory BackendConfig.fromEnvironment() => BackendConfig.parse(
    backend: const String.fromEnvironment('BACKEND', defaultValue: 'firebase'),
    baseUrl: const String.fromEnvironment('BASE_URL'),
    repos: const String.fromEnvironment('SELFHOSTED_REPOS'),
  );

  final Backend backend;
  final Uri? baseUrl;
  final Set<SelfhostedRepo> repos;

  bool uses(SelfhostedRepo repo) =>
      backend == Backend.selfhosted && repos.contains(repo);
}
