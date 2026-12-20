import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/skills/http_skills_repository.dart';
import 'package:photobooking/data/skills/photographer_skills.dart';
import 'package:photobooking/data/skills/skill_taxonomy.dart';
import 'package:photobooking/data/skills/skills_providers.dart';
import 'package:photobooking/data/skills/skills_repository.dart';
import 'package:photobooking/data/skills/skills_server_info.dart';

import '../http/mock_api.dart';

const skills = PhotographerSkills(
  specialties: [
    SpecialtySkill(id: 'portrait', level: 3, evidencePostIds: ['p1']),
  ],
  styles: ['film'],
  languages: ['vi'],
  yearsExperience: 4,
);

void contract(String name, Future<SkillsRepository> Function() create) {
  group('$name contract', () {
    test('a photographer without skills loads as empty, not scored', () async {
      final snap = await (await create()).load('nobody');
      expect(snap.skills, PhotographerSkills.empty);
      expect(snap.server, SkillsServerInfo.none);
    });

    test('save then load returns the same skills', () async {
      final repo = await create();
      await repo.save('u1', skills);
      expect((await repo.load('u1')).skills, skills);
    });

    test('a second save replaces lists and clears years', () async {
      final repo = await create();
      await repo.save('u1', skills);
      const next = PhotographerSkills(
        specialties: [SpecialtySkill(id: 'wedding')],
        styles: ['minimal'],
        languages: ['en'],
      );
      await repo.save('u1', next);
      expect((await repo.load('u1')).skills, next);
    });

    test('photographers are kept apart', () async {
      final repo = await create();
      await repo.save('u1', skills);
      expect((await repo.load('u2')).skills, PhotographerSkills.empty);
    });
  });
}

void main() {
  contract('fake', () async => FakeSkillsRepository());

  test('the fake counts calls, seeds and fails on demand', () async {
    final repo = FakeSkillsRepository()..seed('u1', skills);
    expect((await repo.load('u1')).skills, skills);
    expect(repo.loadCalls, 1);
    repo.failSaveWith = StateError('offline');
    await expectLater(
      repo.save('u1', PhotographerSkills.empty),
      throwsStateError,
    );
    expect(repo.stored('u1'), skills);
    expect(repo.saveCalls, 1);
    repo.failLoadWith = StateError('offline');
    await expectLater(repo.load('u1'), throwsStateError);
  });

  test(
    'the fake returns the seeded server info and keeps it across saves',
    () async {
      const info = SkillsServerInfo(
        completeness: 75,
        next: CompletenessStepCode.styles,
      );
      final repo = FakeSkillsRepository()
        ..seed('u1', skills)
        ..seedServer('u1', info);
      expect((await repo.load('u1')).server, info);
      await repo.save('u1', PhotographerSkills.initial);
      expect((await repo.load('u1')).server, info);
    },
  );

  group('HTTP adapter', () {
    test('save PUTs the client part only; load reads the server fields', () async {
      Object? sent;
      final mock = MockApi({
        'PUT /v1/me/photographer/skills': (r) {
          sent = jsonDecode(r.body);
          return (200, <String, Object?>{});
        },
        'GET /v1/photographers/u1/skills': (_) => (
          200,
          {
            ...skillsToMap(skills),
            'completeness': 85,
            'completenessNext': 'audiences',
            'completenessNextAfter': 95,
            'updatedAt': '2026-10-02T08:00:00.000Z',
            'evidenceRemovedAt': '2026-10-02T08:30:00.000Z',
          },
        ),
      });
      final repo = HttpSkillsRepository(mock.api());
      await repo.save('u1', skills);
      expect(sent, skillsToMap(skills));
      final snap = await repo.load('u1');
      expect(snap.skills, skills);
      expect(
        snap.server,
        SkillsServerInfo(
          completeness: 85,
          next: CompletenessStepCode.audiences,
          nextAfter: 95,
          evidenceRemovedAt: DateTime.utc(2026, 10, 2, 8, 30),
        ),
      );
      expect(snap.server.evidenceRemovedAt!.isUtc, isTrue);
    });

    test('an unknown photographer loads as empty, not scored', () async {
      final snap = await HttpSkillsRepository(MockApi().api()).load('nobody');
      expect(snap.skills, PhotographerSkills.empty);
      expect(snap.server, SkillsServerInfo.none);
    });

    test('malformed server fields read as null; other errors surface', () async {
      final mock = MockApi({
        'GET /v1/photographers/u2/skills': (_) => (
          200,
          {
            ...skillsToMap(skills),
            'completeness': 140,
            'completenessNext': 'bogus',
            'completenessNextAfter': '95',
            'evidenceRemovedAt': 'not a date',
          },
        ),
        'GET /v1/photographers/u3/skills': (_) => (500, apiError('internal')),
      });
      final repo = HttpSkillsRepository(mock.api());
      expect((await repo.load('u2')).server, SkillsServerInfo.none);
      await expectLater(repo.load('u3'), throwsA(isA<ApiException>()));
    });
  });

  test('providers: built-in catalogue and one read per photographer', () async {
    final repo = FakeSkillsRepository()
      ..seed('u1', skills)
      ..seedServer('u1', const SkillsServerInfo(completeness: 90));
    final container = ProviderContainer(
      overrides: [skillsRepositoryProvider.overrideWithValue(repo)],
      retry: (_, _) => null,
    );
    addTearDown(container.dispose);
    expect(
      container.read(skillCatalogProvider).ids(SkillGroup.language),
      hasLength(5),
    );
    final a = container.listen(photographerSkillsProvider('u1'), (_, _) {});
    final b = container.listen(
      photographerSkillsSnapshotProvider('u1'),
      (_, _) {},
    );
    addTearDown(a.close);
    addTearDown(b.close);
    expect(
      await container.read(photographerSkillsProvider('u1').future),
      skills,
    );
    expect(
      (await container.read(photographerSkillsSnapshotProvider('u1').future))
          .server
          .completeness,
      90,
    );
    expect(repo.loadCalls, 1);
  });
}
