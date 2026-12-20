import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/money/http_normalisation_repository.dart';
import 'package:photobooking/data/money/normalisation.dart';

import '../http/mock_api.dart';

Map<String, Object?> _wire(int left, {String? via}) => {
  'freeOrdersLeft': left,
  'freeOrdersTotal': 3,
  'gateActive': left == 0,
  'items': [
    {'code': 'phone', 'met': via != null, 'via': via},
  ],
  'standardisedAt': null,
};

void main() {
  late FakeRealtimeChannel channel;
  setUp(() {
    channel = FakeRealtimeChannel();
    RealtimeChannelHolder.current = channel;
  });
  tearDown(() => RealtimeChannelHolder.current = null);

  test(
    'status reads /v1/me/normalisation and refetches on its topic',
    () async {
      var round = 0;
      final api = MockApi({
        'GET /v1/me/normalisation': (_) =>
            (200, _wire(round++ == 0 ? 3 : 2, via: 'staff')),
      });
      final got = <NormalisationStatus>[];
      final sub = HttpNormalisationRepository(api.api())
          .watchStatus('u1')
          .listen(got.add);
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(got.single.freeOrdersLeft, 3);
      expect(got.single.items.single.via, 'staff');
      expect(got.single.standardisedAt, isNull);
      channel.emit(
        const ChangeEvent(topic: 'user:u1:normalisation', kind: 'changed'),
      );
      await Future<void>.delayed(const Duration(milliseconds: 450));
      expect(got.last.freeOrdersLeft, 2);
      await sub.cancel();
    },
  );

  test('a body of the wrong shape is a FormatException', () {
    expect(() => NormalisationStatus.fromJson('x'), throwsFormatException);
    expect(
      () => NormalisationStatus.fromJson({'items': []}),
      throwsFormatException,
    );
  });
}
