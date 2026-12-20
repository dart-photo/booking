// test/data/jobs/job_wire_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/payments.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/job_draft.dart';
import 'package:photobooking/data/jobs/job_wire.dart';
import 'package:photobooking/data/jobs/quote.dart';
import 'package:photobooking/data/jobs/quote_draft.dart';

import '../events/openapi_schema_check.dart';
import 'job_wire_fixtures.dart';

void main() {
  final contract = OpenApiSchemaCheck();

  test('the fixtures conform to the contract', () {
    expect(contract.validate('Job', wireJob()), isEmpty);
    expect(contract.validate('Quote', wireQuote()), isEmpty);
  });

  test('a Job read off the wire carries every field', () {
    final wire = jobFromJson(wireJob());
    expect(wire.id, 'job1');
    expect(wire.references.map((r) => r.path), ['f1', 'f2']);
    expect(wire.checkout?.quoteId, 'ph1');
    expect(wire.expiringNotifiedAt, isNull);
    expect(wire.referencesPurgeAfter, isNull);
  });

  test('a Job with every nullable empty reads', () {
    final json = wireJob()
      ..['budget'] = null
      ..['awardedTo'] = null
      ..['checkout'] = null
      ..['closedAt'] = null
      ..['quotesSeenAt'] = null
      ..['awardedQuoteId'] = null
      ..['bookingId'] = null
      ..['references'] = <Object?>[]
      ..['wants'] = {'editedCount': null, 'deliveryDays': null};
    expect(contract.validate('Job', json), isEmpty);
    final job = jobFromJson(json);
    expect(job.budget, isNull);
    expect(job.checkout, isNull);
    expect(job.wants, const JobWants());
    expect(job.references, isEmpty);
  });

  test('a Quote read off the wire is keyed by the photographer', () {
    final wire = quoteFromJson(wireQuote());
    expect(wire.id, 'ph1');
    expect(wire.status, QuoteStatus.notSelected);
  });

  test('a JobInvite is keyed by the photographer', () {
    final json = {
      'jobId': 'job1',
      'photographerId': 'ph1',
      'customerId': 'cus1',
      'fit': 70,
      'jobStatus': 'open',
      'createdAt': '2026-12-07T02:00:00.000Z',
      'seenAt': null,
    };
    expect(contract.validate('JobInvite', json), isEmpty);
    final i = jobInviteFromJson(json);
    expect(i.id, 'ph1');
    expect(i.fit, 70);
    expect(i.seenAt, isNull);
    expect(i.createdAt, DateTime.utc(2026, 12, 7, 2));
  });

  test('an OpenJobItem carries the job, fit, invite and lock (myQuote is not carried)', () {
    final json = {
      'job': wireJob(),
      'fit': 80,
      'invited': true,
      'locked': true,
      'myQuote': wireQuote(),
    };
    expect(contract.validate('OpenJobItem', json), isEmpty);
    final wire = openJobItemFromJson(json);
    expect(wire.job.id, 'job1');
    expect(wire.fit, 80);
    expect(wire.invited, isTrue);
    expect(wire.locked, isTrue);
    final none = openJobItemFromJson({
      'job': wireJob(),
      'fit': null,
      'invited': false,
      'locked': false,
      'myQuote': null,
    });
    expect(none.fit, isNull);
  });

  test('a row without its id or a time is malformed, not a half model', () {
    for (final bad in [
      wireJob()..remove('id'),
      wireJob()..['createdAt'] = 'not a time',
    ]) {
      expect(
        () => jobFromJson(bad),
        throwsA(
          isA<ApiException>().having((e) => e.code, 'code', ApiException.malformed),
        ),
      );
    }
    expect(
      () => quoteFromJson(wireQuote()..remove('photographerId')),
      throwsA(isA<ApiException>()),
    );
    expect(() => jobFromJson('x'), throwsA(isA<ApiException>()));
  });

  test('an unknown enum code reads as the safe value of the model', () {
    final job = jobFromJson(wireJob()..['status'] = 'archived');
    expect(job.status, JobStatus.closed);
  });

  group('request bodies', () {
    const draft = JobDraft(
      draftId: 'd1',
      specialtyId: 'portrait',
      title: 'Chụp ảnh chân dung ở Hoàn Kiếm',
      description: 'Mô tả',
      references: [
        JobReference(url: 'https://cdn.test/f1.jpg', path: 'f1'),
        JobReference(url: 'https://cdn.test/f2.jpg', path: 'f2'),
      ],
      schedule: JobSchedule(
        kind: ScheduleKind.fixed,
        day: '2026-12-20',
        start: '08:00',
        end: '10:00',
        durationMinutes: 120,
      ),
      area: JobDraftArea(
        areaId: 'hn',
        name: 'Hoàn Kiếm, Hà Nội',
        lat: 21.0285,
        lng: 105.8542,
      ),
      budget: JobBudget(min: 1000000, max: 2000000),
      wants: JobWants(editedCount: 20),
      allowedProviders: AllowedProviders.studio,
      deadlineDays: 5,
    );

    test('create names the reference files and conforms to JobInput', () {
      final body = jobBody(draft, create: true);
      expect(contract.validate('JobInput', body), isEmpty);
      expect(body['referenceFileIds'], ['f1', 'f2']);
      expect(body.containsKey('references'), isFalse);
      expect(body.containsKey('draftId'), isFalse);
      expect(body.containsKey('jobId'), isFalse);
      expect(body['deadlineDays'], 5);
      expect(body['allowedProviders'], 'studio');
    });

    test('update leaves the deadline out and a missing budget goes as null', () {
      final body = jobBody(draft.copyWith(clearBudget: true), create: false);
      expect(contract.validate('JobInput', body), isEmpty);
      expect(body.containsKey('deadlineDays'), isFalse);
      expect(body['budget'], isNull);
      expect(body.containsKey('budget'), isTrue);
    });

    test('a quote conforms to SubmitQuoteRequest and carries no job id', () {
      final body = quoteBody(
        const QuoteDraft(
          jobId: 'job1',
          price: 1800000,
          message: 'Mình chụp tự nhiên, giao ảnh trong một tuần.',
          albumId: 'alb1',
          proposal: QuoteProposal(day: '2026-12-21', start: '08:00', end: '10:00'),
        ),
      );
      expect(contract.validate('SubmitQuoteRequest', body), isEmpty);
      expect(body.containsKey('jobId'), isFalse);
      expect(body['proposal'], {'day': '2026-12-21', 'start': '08:00'});
    });

    test('accept and invite bodies conform', () {
      final accept = acceptQuoteBody(
        placeName: 'Công viên Tao Đàn',
        note: 'Đến sớm 10 phút',
        method: PayMethod.momo,
      );
      expect(contract.validate('AcceptQuoteRequest', accept), isEmpty);
      expect(accept['method'], 'momo');
      expect(
        acceptQuoteBody(placeName: 'X', method: PayMethod.bankQr).containsKey('note'),
        isFalse,
      );
      expect(
        contract.validate('InviteToJobRequest', {'photographerIds': ['a', 'b']}),
        isEmpty,
      );
    });
  });

  test('the job models and wire carry no Firebase import', () {
    for (final f in const [
      'lib/data/jobs/job.dart',
      'lib/data/jobs/quote.dart',
      'lib/data/jobs/job_wire.dart',
      'lib/data/jobs/job_topics.dart',
      'lib/data/jobs/http_job_repository.dart',
    ]) {
      final text = File(f).readAsStringSync();
      expect(text.contains('cloud_firestore'), isFalse, reason: f);
      expect(text.contains('cloud_functions'), isFalse, reason: f);
    }
  });
}
