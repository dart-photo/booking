// test/data/http/http_adapters_test.dart
import 'dart:convert';
import 'dart:io';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/auth/auth_repository.dart';
import 'package:photobooking/data/contact/contact_link_repository.dart';
import 'package:photobooking/data/contact/http_contact_link_repository.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/photographer/http_photographer_contact_repository.dart';
import 'package:photobooking/data/photographer/photographer_contact.dart';
import 'package:photobooking/data/user/http_user_contact_repository.dart';
import 'package:photobooking/data/user/http_user_repository.dart';
import 'package:photobooking/data/user/user_contact_repository.dart';
import 'package:photobooking/data/user/user_profile.dart';

import 'mock_api.dart';

const _contactJson = {
  'phone': '+84903123456',
  'phoneVerified': false,
  'allowZalo': true,
  'allowWhatsApp': false,
  'updatedAt': '2026-10-01T00:00:00.000Z',
};

Map<String, Object?> _profile(String name, {String? role}) => {
  'id': 'u1',
  'displayName': name,
  'role': role,
  'avatarUrl': null,
};

void main() {
  setUp(() {
    RealtimeChannelHolder.current = FakeRealtimeChannel();
  });

  tearDown(() {
    RealtimeChannelHolder.current = null;
  });

  test(
    'user contact: 404 reads as "none yet", a stored contact maps',
    () async {
      final api = MockApi();
      final repo = HttpUserContactRepository(api: api.api());
      expect(await repo.watch('u1').first, isNull);
      api.routes['GET /v1/users/u1/contact'] = (_) => (200, _contactJson);
      expect(
        await repo.watch('u1').first,
        const UserContact(phone: '+84903123456'),
      );
    },
  );

  test('user contact: save sends exactly the contract body', () async {
    final api = MockApi({
      'PUT /v1/users/u1/contact': (r) {
        expect(jsonDecode(r.body), {
          'phone': '+84903123456',
          'allowZalo': true,
          'allowWhatsApp': false,
        });
        return (200, _contactJson);
      },
    });
    final repo = HttpUserContactRepository(api: api.api());
    await repo.save(
      'u1',
      phone: '+84903123456',
      allowZalo: true,
      allowWhatsApp: false,
    );
    expect(api.calls, ['PUT /v1/users/u1/contact']);
  });

  test('ensureProfile sends PUT /v1/me', () async {
    final api = MockApi({
      'PUT /v1/me': (r) {
        expect(jsonDecode(r.body), {
          'displayName': 'Lan',
          'avatarUrl': 'https://lh3.googleusercontent.com/a.jpg',
        });
        return (201, _profile('Lan'));
      },
      'PUT /v1/users/u1/role': (r) {
        expect(jsonDecode(r.body), {'role': 'photographer'});
        return (200, _profile('Lan', role: 'photographer'));
      },
    });
    final repo = HttpUserRepository(api: api.api());
    final p = await repo.ensureProfile(
      const AuthUser(
        uid: 'u1',
        email: 'lan@example.com',
        displayName: 'Lan',
        photoUrl: 'https://lh3.googleusercontent.com/a.jpg',
      ),
    );
    expect(p.needsRole, isTrue);
    expect(p.email, 'lan@example.com');
    await repo.setRole('u1', UserRole.photographer);
    expect(api.calls, ['PUT /v1/me', 'PUT /v1/users/u1/role']);
  });

  test('setDisplayName before the profile exists creates it', () async {
    var created = false;
    final api = MockApi({
      'PATCH /v1/users/u1': (_) =>
          created ? (200, _profile('Minh')) : (404, apiError('not_found')),
      'PUT /v1/me': (_) {
        created = true;
        return (201, _profile('Minh'));
      },
    });
    await HttpUserRepository(api: api.api()).setDisplayName('u1', 'Minh');
    expect(api.calls, [
      'PATCH /v1/users/u1',
      'PUT /v1/me',
      'PATCH /v1/users/u1',
    ]);
  });

  test(
    'UserRepository.watch refetches when the user:<uid> event arrives',
    () async {
      fakeAsync((async) {
        final channel = FakeRealtimeChannel();
        var version = 1;
        final api = MockApi({
          'GET /v1/users/u1': (_) => (200, _profile('Lan $version')),
        });
        final repo = HttpUserRepository(api: api.api(), channel: channel);
        final emitted = <UserProfile?>[];
        final sub = repo.watch('u1').listen(emitted.add);

        async.flushMicrotasks();
        expect(emitted.length, 1);
        expect(emitted.last?.displayName, 'Lan 1');

        version = 2;
        channel.emit(const ChangeEvent(topic: 'user:u1', kind: 'change'));
        async.elapse(const Duration(milliseconds: 300));
        async.flushMicrotasks();

        expect(emitted.length, 2);
        expect(emitted.last?.displayName, 'Lan 2');

        sub.cancel();
      });
    },
  );

  test(
    'UserContactRepository.watch refetches when the user:<uid>:contact event arrives',
    () async {
      fakeAsync((async) {
        final channel = FakeRealtimeChannel();
        var phone = '+84903123456';
        final api = MockApi({
          'GET /v1/users/u1/contact': (_) => (200, {
            'phone': phone,
            'phoneVerified': false,
            'allowZalo': true,
            'allowWhatsApp': false,
            'updatedAt': '2026-10-01T00:00:00.000Z',
          }),
        });
        final repo = HttpUserContactRepository(
          api: api.api(),
          channel: channel,
        );
        final emitted = <UserContact?>[];
        final sub = repo.watch('u1').listen(emitted.add);

        async.flushMicrotasks();
        expect(emitted.length, 1);
        expect(emitted.last?.phone, '+84903123456');

        phone = '+84999999999';
        channel.emit(
          const ChangeEvent(topic: 'user:u1:contact', kind: 'change'),
        );
        async.elapse(const Duration(milliseconds: 300));
        async.flushMicrotasks();

        expect(emitted.length, 2);
        expect(emitted.last?.phone, '+84999999999');

        sub.cancel();
      });
    },
  );

  test(
    'watchChannels, watchNumbers, watchServiceArea refetch on their topics',
    () async {
      fakeAsync((async) {
        final channel = FakeRealtimeChannel();
        var radius = 20;
        var phone = '+84903123456';
        var call = true;
        final api = MockApi({
          'GET /v1/photographers/p1/service-area': (_) => (200, {
            'city': 'Hà Nội',
            'radiusKm': radius,
          }),
          'GET /v1/photographers/p1/contact-numbers': (_) => (200, {
            'phone': phone,
          }),
          'GET /v1/photographers/p1/contact-channels': (_) => (200, {
            'call': call,
            'zalo': false,
            'whatsapp': false,
            'acceptInquiries': true,
          }),
        });
        final repo = HttpPhotographerContactRepository(
          api: api.api(),
          channel: channel,
        );

        final areas = <ServiceArea?>[];
        final numbers = <ContactNumbers?>[];
        final channels = <ContactChannels?>[];

        final subArea = repo.watchServiceArea('p1').listen(areas.add);
        final subNum = repo.watchNumbers('p1').listen(numbers.add);
        final subCh = repo.watchChannels('p1').listen(channels.add);

        async.flushMicrotasks();
        expect(areas.last?.radiusKm, 20);
        expect(numbers.last?.phone, '+84903123456');
        expect(channels.last?.call, isTrue);

        radius = 30;
        call = false;
        channel.emit(
          const ChangeEvent(topic: 'photographer:p1', kind: 'change'),
        );
        async.elapse(const Duration(milliseconds: 300));
        async.flushMicrotasks();

        expect(areas.length, 2);
        expect(areas.last?.radiusKm, 30);
        expect(channels.length, 2);
        expect(channels.last?.call, isFalse);

        phone = '+84988888888';
        channel.emit(
          const ChangeEvent(topic: 'photographer:p1:private', kind: 'change'),
        );
        async.elapse(const Duration(milliseconds: 300));
        async.flushMicrotasks();

        expect(numbers.length, 2);
        expect(numbers.last?.phone, '+84988888888');

        subArea.cancel();
        subNum.cancel();
        subCh.cancel();
      });
    },
  );

  test('no fetchThenLocal call site remains', () {
    final libDir = Directory('lib');
    final dartFiles = libDir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
    for (final file in dartFiles) {
      final content = file.readAsStringSync();
      expect(
        content.contains('fetchThenLocal'),
        isFalse,
        reason: 'found fetchThenLocal in ${file.path}',
      );
      expect(
        content.contains('local_watch.dart'),
        isFalse,
        reason: 'found local_watch.dart in ${file.path}',
      );
    }
  });

  test(
    'photographer contact: one PUT for the setup, 404 reads as null, a 403 is an error',
    () async {
      final api = MockApi({
        'PUT /v1/photographers/p1/contact-setup': (r) {
          expect(jsonDecode(r.body), {
            'area': {'city': 'Hà Nội', 'radiusKm': 20},
            'channels': {
              'call': true,
              'zalo': false,
              'whatsapp': false,
              'acceptInquiries': true,
            },
            'numbers': {'phone': '+84903123456'},
          });
          return (204, null);
        },
        'GET /v1/photographers/p2/contact-numbers': (_) =>
            (403, apiError('permission_denied')),
      });
      final repo = HttpPhotographerContactRepository(api: api.api());
      expect(await repo.watchChannels('p1').first, isNull);
      await repo.completeContactSetup(
        'p1',
        area: const ServiceArea(city: 'Hà Nội', radiusKm: 20),
        channels: const ContactChannels(call: true),
        numbers: const ContactNumbers(phone: '+84903123456'),
      );
      await expectLater(
        repo.watchNumbers('p2').first,
        throwsA(
          isA<ApiException>().having(
            (e) => e.code,
            'code',
            'permission_denied',
          ),
        ),
      );
    },
  );

  test(
    'contact link: URL on success, contact_locked → locked, anything else → unavailable, in-app sends nothing',
    () async {
      final api = MockApi({
        'POST /v1/contact-links': (r) {
          final body = jsonDecode(r.body) as Map<String, Object?>;
          return switch (body['bookingId']) {
            'b_ok' => (200, {'url': 'https://zalo.me/84912345678'}),
            'b_locked' => (403, apiError('contact_locked')),
            _ => (404, apiError('not_found')),
          };
        },
      });
      final repo = HttpContactLinkRepository(api: api.api());
      expect(
        await repo.link(
          subject: const ContactSubject.booking('b_ok'),
          channel: ContactChannel.zalo,
        ),
        Uri.parse('https://zalo.me/84912345678'),
      );
      Matcher error(ContactLinkError e) => throwsA(
        isA<ContactLinkException>().having((x) => x.error, 'error', e),
      );
      await expectLater(
        repo.link(
          subject: const ContactSubject.booking('b_locked'),
          channel: ContactChannel.call,
        ),
        error(ContactLinkError.locked),
      );
      await expectLater(
        repo.link(
          subject: const ContactSubject.booking('nope'),
          channel: ContactChannel.call,
        ),
        error(ContactLinkError.unavailable),
      );
      final before = api.requests.length;
      await expectLater(
        repo.link(
          subject: const ContactSubject.booking('b_ok'),
          channel: ContactChannel.inApp,
        ),
        error(ContactLinkError.unavailable),
      );
      expect(api.requests.length, before);
    },
  );

  test('a body that is not the contract shape is "malformed"', () async {
    final api = MockApi({
      'GET /v1/users/u1': (_) => (200, {'name': 'x'}),
    });
    await expectLater(
      HttpUserRepository(api: api.api()).watch('u1').first,
      throwsA(
        isA<ApiException>().having(
          (e) => e.code,
          'code',
          ApiException.malformed,
        ),
      ),
    );
  });
}
