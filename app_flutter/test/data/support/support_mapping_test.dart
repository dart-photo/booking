import 'package:flutter_test/flutter_test.dart';
import '../../support/fake_support_repository.dart';

void main() {
  group('Support mapping tests', () {
    test('watchThread of a missing help thread emits null', () async {
      final fake = FakeSupportRepository();
      addTearDown(fake.dispose);

      final stream = fake.watchThread('help_u1');
      expect(await stream.first, isNull);
    });

    test('send without threadId calls sendSupportMessage with threadId null and returns help_{uid}', () async {
      final fake = FakeSupportRepository();
      addTearDown(fake.dispose);

      final returnedId = await fake.send(text: 'Xin chào', clientId: 'c1');
      expect(returnedId, 'help_test_user');
      expect(fake.sentCalls.length, 1);
      expect(fake.sentCalls[0].threadId, isNull);
      expect(fake.sentCalls[0].text, 'Xin chào');
      expect(fake.sentCalls[0].clientId, 'c1');
    });
  });
}
