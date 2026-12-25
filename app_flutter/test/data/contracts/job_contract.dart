// test/data/contracts/job_contract.dart
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/core/payments.dart';
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/job_draft.dart';
import 'package:photobooking/data/jobs/job_repository.dart';
import 'package:photobooking/data/jobs/job_rules.dart';
import 'package:photobooking/data/jobs/quote.dart';
import 'package:photobooking/data/jobs/quote_draft.dart';

import 'contract_world.dart';

/// The jobs of the `instant` block of `contract-world.json` (#57): the Hà Nội
/// job (open to all, An's quote of 1 800 000) and the Huế job (artists only,
/// Dũng is the artist). The customer is Lan; Cúc is a studio.
class JobContractWorld {
  JobContractWorld._(this._j);

  static JobContractWorld load() => JobContractWorld._(
    (jsonDecode(File(contractWorldPath).readAsStringSync())
            as Map<String, dynamic>)['instant']
        as Map<String, dynamic>,
  );

  final Map<String, dynamic> _j;

  String get photographer => _j['photographer'] as String;
  String get artist => _j['artist'] as String;
  String get studio => _j['studio'] as String;
  String get hnId => (_j['hn'] as Map<String, dynamic>)['id'] as String;
  int get hnQuotePrice =>
      (_j['hn'] as Map<String, dynamic>)['quotePrice'] as int;
  String get hueId => (_j['hue'] as Map<String, dynamic>)['id'] as String;
}

/// [as] gives the repository acting as one user.
class JobHarness {
  const JobHarness({required this.as});
  final JobRepository Function(String uid) as;
}

/// Reads the seeded world (the two jobs, An's quote, who sees what) and runs
/// two writes that can run any number of times. The first leaves the world as
/// it found it: Dũng submits a quote
/// on the Hà Nội job and withdraws it (a withdrawn quote can be submitted
/// again, so the case runs any number of times). Cúc cannot take part: her
/// service area is TP.HCM, so the Hà Nội job is `not_eligible` to her. Runs on
/// the HTTP adapter (`--tags selfhosted`); the fake repository has no server
/// to agree with.
void jobRepositoryContract(
  String name,
  Future<JobHarness> Function(JobContractWorld world) make,
) {
  group('$name JobRepository contract', () {
    final world = JobContractWorld.load();
    final customer = ContactWorld.load().customer;

    test('An sees the Hà Nội job with a fit, and her quote of 1 800 000', () async {
      final h = await make(world);
      final repo = h.as(world.photographer);
      final items = await repo.openJobs(const OpenJobsFilter());
      final hn = items.where((i) => i.job.id == world.hnId).single;
      expect(hn.fit, greaterThan(0));
      expect(hn.locked, isFalse);
      expect(hn.job.status, JobStatus.open);
      expect(hn.job.customerId, customer);
      expect(hn.job.area.cityKey, 'hanoi');

      final quote = await repo.myQuote(world.hnId);
      expect(quote, isNotNull);
      expect(quote!.status, QuoteStatus.submitted);
      expect(quote.terms.price, world.hnQuotePrice);
      expect(quote.photographerId, world.photographer);
      expect(quote.id, world.photographer);
      expect((await repo.watchMyQuote(world.hnId).first)?.terms.price, world.hnQuotePrice);
      expect(
        (await repo.watchMyQuotes().first).map((q) => q.jobId),
        contains(world.hnId),
      );
    });

    test('Dũng sees the Huế job, which is for artists, in his fit list; Cúc never does', () async {
      final h = await make(world);
      // Near is the photographer's service area (the city, or the radius around
      // a center), not the whole country: Dũng works in Hà Nội, so the Huế job
      // is in his fit list only (his match) and the Hà Nội job is in both.
      final dungFit = await h
          .as(world.artist)
          .openJobs(const OpenJobsFilter(mode: OpenJobsMode.fit));
      final hue = dungFit.where((i) => i.job.id == world.hueId);
      expect(hue, hasLength(1), reason: 'Dũng, fit');
      expect(hue.single.locked, isFalse);
      final dungNear = await h
          .as(world.artist)
          .openJobs(const OpenJobsFilter(mode: OpenJobsMode.near));
      expect(
        dungNear.map((i) => i.job.id),
        isNot(contains(world.hueId)),
        reason: 'Dũng, near',
      );
      expect(dungNear.map((i) => i.job.id), contains(world.hnId));
      for (final mode in OpenJobsMode.values) {
        final cuc = await h.as(world.studio).openJobs(OpenJobsFilter(mode: mode));
        expect(
          cuc.map((i) => i.job.id),
          isNot(contains(world.hueId)),
          reason: 'Cúc, ${mode.name}',
        );
      }
    });

    test('the customer lists two jobs and reads either; a stranger is denied', () async {
      final h = await make(world);
      final repo = h.as(customer);
      final jobs = await repo.watchMyJobs().first;
      expect(jobs.map((j) => j.id), containsAll([world.hnId, world.hueId]));
      final hn = await repo.getJob(world.hnId);
      expect(hn?.title, isNotEmpty);
      expect(hn?.allowedProviders, AllowedProviders.all);
      expect((await repo.getJob(world.hueId))?.allowedProviders, AllowedProviders.artist);
      expect(await repo.invitedIds(world.hnId), isA<List<String>>());

      final quotes = await repo.watchQuotes(world.hnId).first;
      expect(quotes.map((q) => q.photographerId), contains(world.photographer));

      // A photographer who did not quote or get invited reads neither the
      // list of quotes nor the closed customer-only view.
      await expectLater(
        h.as(world.studio).watchQuotes(world.hnId).first,
        throwsA(const JobError('permission_denied')),
      );
    });

    test('an unknown job reads as null', () async {
      final h = await make(world);
      expect(await h.as(customer).getJob('ctr_job_missing'), isNull);
      expect(await h.as(world.photographer).myQuote('ctr_job_missing'), isNull);
    });

    test('a photographer with no invite has none unseen', () async {
      final h = await make(world);
      expect(await h.as(world.photographer).watchUnseenInviteCount().first, 0);
    });

    test('write round trip: Dũng submits a quote on the Hà Nội job and withdraws it', () async {
      final h = await make(world);
      final dung = h.as(world.artist);
      // An earlier run that stopped in the middle left its quote submitted.
      if ((await dung.myQuote(world.hnId))?.status == QuoteStatus.submitted) {
        await dung.withdrawQuote(world.hnId);
      }

      final sent = await dung.submitQuote(
        QuoteDraft(
          jobId: world.hnId,
          price: 1500000,
          editedCount: 20,
          deliveryDays: 7,
          revisions: 1,
          message: 'Mình chụp tự nhiên, giao ảnh chỉnh trong một tuần.',
        ),
      );
      expect(sent.fit, isNonNegative);
      final mine = await dung.myQuote(world.hnId);
      expect(mine?.status, QuoteStatus.submitted);
      expect(mine?.terms.price, 1500000);
      expect(mine?.id, world.artist);

      final seenByCustomer = await h.as(customer).watchQuotes(world.hnId).first;
      expect(
        seenByCustomer.map((q) => q.photographerId),
        containsAll([world.photographer, world.artist]),
      );

      await dung.withdrawQuote(world.hnId);
      expect((await dung.myQuote(world.hnId))?.status, QuoteStatus.withdrawn);
      // Withdrawing twice is a refusal, not a second write.
      await expectLater(
        dung.withdrawQuote(world.hnId),
        throwsA(const JobError('conflict')),
      );
    });

    test('write flow: Lan posts a job open to all, An quotes, Lan accepts and gets a checkout', () async {
      final h = await make(world);
      final lan = h.as(customer);
      final an = h.as(world.photographer);
      const title = 'Hợp đồng thử: chụp chân dung Hà Nội';
      final now = DateTime.now().toUtc();

      // Accepting does not award the job: it only holds a checkout for 30
      // minutes (the award follows the payment), and the job stays open and
      // counts against Lan's limit of three open jobs, two of which are the
      // seeded ones. So the case keeps one job of its own and reuses it on the
      // next run (accepting again replaces the held checkout) instead of
      // piling up jobs. When the old one is about to expire it tries to close
      // it (refused while a checkout is held) and posts a new one.
      final marker = (await lan.watchMyJobs().first)
          .where((j) => j.title == title && j.status == JobStatus.open)
          .firstOrNull;
      String? jobId;
      if (marker != null) {
        if (marker.quoteDeadline.isAfter(now.add(const Duration(minutes: 5)))) {
          jobId = marker.id;
        } else {
          try {
            await lan.closeJob(marker.id);
          } on JobError catch (e) {
            if (e.code != 'conflict') rethrow;
          }
        }
      }
      if (jobId == null) {
        // The shoot day is far ahead so An's day is free; a seed that books
        // her that day would make her quote `day_taken`.
        final vn = now.add(const Duration(hours: 7, days: 40));
        final day =
            '${vn.year}-${vn.month.toString().padLeft(2, '0')}-${vn.day.toString().padLeft(2, '0')}';
        final ({String jobId, int matched}) created;
        try {
          created = await lan.createJob(
          JobDraft(
            specialtyId: 'portrait',
            title: title,
            description: 'Chạy thử hợp đồng, không phải việc thật.',
            schedule: JobSchedule(
              kind: ScheduleKind.fixed,
              day: day,
              start: '08:00',
              end: '10:00',
              durationMinutes: 120,
            ),
            area: const JobDraftArea(
              areaId: 'hoan_kiem',
              name: 'Hoàn Kiếm, Hà Nội',
              lat: 21.0285,
              lng: 105.8542,
            ),
            budget: const JobBudget(min: 1000000, max: 2000000),
            wants: const JobWants(editedCount: 30, deliveryDays: 7),
            deadlineDays: 7,
          ),
          );
        } on JobError catch (e) {
          if (e.code != 'limit_exceeded') rethrow;
          fail(
            'Lan already has three open jobs: the previous contract job is '
            'about to expire but still holds a checkout (30 minutes). Wait '
            'for it to lapse, then run the suite again.',
          );
        }
        expect(created.jobId, isNotEmpty);
        jobId = created.jobId;
      }
      final fresh = await lan.getJob(jobId);
      expect(fresh?.status, JobStatus.open);
      expect(fresh?.allowedProviders, AllowedProviders.all);
      expect(fresh?.customerId, customer);

      // An has no match row on this job: a quote needs only the service area
      // (Hà Nội) and the provider type, not a seeded fit.
      // A quote that is still submitted is reused: the backend refuses a
      // resubmit while a checkout is held on it (`conflict`).
      final existing = await an.myQuote(jobId);
      if (existing == null || existing.status == QuoteStatus.withdrawn) {
        final sent = await an.submitQuote(
          QuoteDraft(
            jobId: jobId,
            price: 1700000,
            editedCount: 30,
            deliveryDays: 7,
            revisions: 1,
            message: 'Mình nhận chụp, giao ảnh chỉnh trong một tuần.',
          ),
        );
        expect(sent.fit, isNonNegative);
      }

      final seen = (await lan.watchQuotes(jobId).first).where(
        (q) => q.photographerId == world.photographer,
      );
      expect(seen, hasLength(1));
      expect(seen.single.status, QuoteStatus.submitted);
      expect(seen.single.terms.price, 1700000);

      final accepted = await lan.acceptQuote(
        jobId: jobId,
        photographerId: world.photographer,
        placeName: 'Hồ Hoàn Kiếm',
        method: PayMethod.momo,
      );
      expect(accepted.bookingId, isNotEmpty);
      expect(accepted.checkout.paymentId, isNotEmpty);
      expect(accepted.checkout.method, PayMethod.momo);
      expect(accepted.checkout.amount, greaterThan(0));
      // The job is still open: the award waits for the payment.
      expect((await lan.getJob(jobId))?.status, JobStatus.open);
    });
  });
}
