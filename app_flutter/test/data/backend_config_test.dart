// test/data/backend_config_test.dart
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/backend_config.dart';

void main() {
  test('the default is Firebase for everything', () {
    final c = BackendConfig.parse(backend: 'firebase');
    expect(c.backend, Backend.firebase);
    for (final r in SelfhostedRepo.values) {
      expect(c.uses(r), isFalse);
    }
  });

  test('selfhosted with a base URL moves the whole slice', () {
    final c = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'http://10.0.2.2:8787',
    );
    expect(c.baseUrl, Uri.parse('http://10.0.2.2:8787'));
    for (final r in SelfhostedRepo.values) {
      expect(c.uses(r), isTrue);
    }
  });

  test('SELFHOSTED_REPOS moves only the listed repositories', () {
    final c = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
      repos: 'userContact, contactLink',
    );
    expect(c.uses(SelfhostedRepo.userContact), isTrue);
    expect(c.uses(SelfhostedRepo.contactLink), isTrue);
    expect(c.uses(SelfhostedRepo.users), isFalse);
    expect(c.uses(SelfhostedRepo.photographerContact), isFalse);
  });

  test('platform code is accepted in SELFHOSTED_REPOS', () {
    final c = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
      repos: 'platform',
    );
    expect(c.uses(SelfhostedRepo.platform), isTrue);
    expect(c.uses(SelfhostedRepo.users), isFalse);
  });

  test('accounts code is accepted in SELFHOSTED_REPOS', () {
    final c = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
      repos: 'accounts',
    );
    expect(c.uses(SelfhostedRepo.accounts), isTrue);
    expect(c.uses(SelfhostedRepo.users), isFalse);
  });

  test('content code is accepted in SELFHOSTED_REPOS (#52)', () {
    final c = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
      repos: 'content',
    );
    expect(c.uses(SelfhostedRepo.content), isTrue);
    expect(c.uses(SelfhostedRepo.accounts), isFalse);
    expect(
      () => BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'https://api.example.vn',
        repos: 'content,posts',
      ),
      throwsArgumentError,
    );
  });

  test('booking code is accepted in SELFHOSTED_REPOS (#54)', () {
    final c = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
      repos: 'booking',
    );
    expect(c.uses(SelfhostedRepo.booking), isTrue);
    expect(c.uses(SelfhostedRepo.chat), isFalse);
    expect(SelfhostedRepo.booking.code, 'booking');
    expect(SelfhostedRepo.delivery.code, 'delivery');
    expect(SelfhostedRepo.events.code, 'events');
    expect(SelfhostedRepo.partner.code, 'partner');
    expect(SelfhostedRepo.instant.code, 'instant');
    expect(SelfhostedRepo.values, hasLength(15));
    expect(SelfhostedRepo.viewpoints.code, 'viewpoints');
    expect(
      () => BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'https://api.example.vn',
        repos: 'booking,bookings',
      ),
      throwsArgumentError,
    );
  });

  test('SELFHOSTED_REPOS=delivery selects delivery alone; BACKEND=selfhosted selects it with the rest', () {
    final alone = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
      repos: 'delivery',
    );
    expect(alone.uses(SelfhostedRepo.delivery), isTrue);
    expect(alone.uses(SelfhostedRepo.booking), isFalse);
    final all = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
    );
    expect(all.uses(SelfhostedRepo.delivery), isTrue);
    expect(const BackendConfig.firebase().uses(SelfhostedRepo.delivery), isFalse);
  });

  test('SELFHOSTED_REPOS=events selects events alone; BACKEND=selfhosted selects it with the rest (#56)', () {
    final alone = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
      repos: 'events',
    );
    expect(alone.uses(SelfhostedRepo.events), isTrue);
    expect(alone.uses(SelfhostedRepo.booking), isFalse);
    expect(alone.uses(SelfhostedRepo.platform), isFalse);
    final all = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
    );
    expect(all.uses(SelfhostedRepo.events), isTrue);
    expect(const BackendConfig.firebase().uses(SelfhostedRepo.events), isFalse);
  });

  test('default selfhosted selects platform', () {
    final c = BackendConfig.parse(
      backend: 'selfhosted',
      baseUrl: 'https://api.example.vn',
    );
    expect(c.uses(SelfhostedRepo.platform), isTrue);
  });

  test('bad values fail loudly at startup', () {
    expect(() => BackendConfig.parse(backend: 'supabase'), throwsArgumentError);
    expect(
      () => BackendConfig.parse(backend: 'selfhosted'),
      throwsArgumentError,
    );
    expect(
      () => BackendConfig.parse(backend: 'selfhosted', baseUrl: 'ftp://x'),
      throwsArgumentError,
    );
    expect(
      () => BackendConfig.parse(
        backend: 'selfhosted',
        baseUrl: 'http://x',
        repos: 'not_a_repo',
      ),
      throwsArgumentError,
    );
  });
}
