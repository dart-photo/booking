import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/studio/studio_repository.dart';

import '../../support/studio_world.dart';

void main() {

  group('listeners', () {
  });

  group('callables', () {
  });

  group('FakeStudioRepository', () {
    test('records calls, emits relations and throws the next error', () async {
      final fake = FakeStudioRepository()
        ..seedRelation(
          makeRelation(id: 'r1', status: RelationStatus.invited),
        );
      final seen = <List<StudioRelation>>[];
      final sub = fake.watchMemberRelations('an').listen(seen.add);
      await Future<void>.delayed(Duration.zero);
      expect(seen.last.map((r) => r.id), ['r1']);

      await fake.respondInvite('r1', accept: true);
      await Future<void>.delayed(Duration.zero);
      expect(fake.calls.last.$1, 'respondInvite');
      expect(fake.calls.last.$2, {'relationId': 'r1', 'accept': true});
      expect(seen.last.single.status, RelationStatus.active);

      fake.nextError = 'rate_limited';
      await expectLater(
        fake.invite('binh'),
        throwsA(isA<StudioError>().having((e) => e.code, 'code', 'rate_limited')),
      );
      await sub.cancel();
    });
  });
}
