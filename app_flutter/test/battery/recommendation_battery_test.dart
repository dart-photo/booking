// test/battery/recommendation_battery_test.dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/content/fake_content_repositories.dart';
import 'package:photobooking/data/content/photographer_summary.dart';
import 'package:photobooking/data/recommendation/availability_lookup.dart';
import 'package:photobooking/data/recommendation/local_recommender.dart';
import 'package:photobooking/data/recommendation/recommendation_models.dart';

import '../support/content_fixtures.dart';

/// Records the `limit` the recommender asks for when it reads the pool.
class _SpyPhotographers extends FakePhotographerRepository {
  _SpyPhotographers(super.photographers);
  final limits = <int>[];

  @override
  Future<List<PhotographerSummary>> candidates({int limit = 200}) {
    limits.add(limit);
    return super.candidates(limit: limit);
  }
}

void main() {
  group('privacy and cost of what this layer asks for', () {
    final files = Directory('lib/data/recommendation')
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();

    test(
      'no coordinates in the query or the signals, and no location dependency',
      () {
        final models = File(
          'lib/data/recommendation/recommendation_models.dart',
        ).readAsStringSync();
        // The query carries a 6-char geohash only; the local ranker decodes it
        // privately, so coordinates may appear there but never in the models.
        for (final banned in [
          'latitude',
          'longitude',
          'double lat',
          'double lng',
          'double? lat',
          'double? lng',
          'LocationRepository',
          'ApproxLocation',
        ]) {
          expect(models, isNot(contains(banned)), reason: banned);
        }
        final local = File('lib/data/recommendation/local_recommender.dart')
            .readAsStringSync();
        expect(local, isNot(contains('LocationRepository')));
        expect(local, isNot(contains('ApproxLocation')));
      },
    );

    test('no listener, timer, ticker, stream or retry loop in the layer', () {
      expect(files, isNotEmpty);
      // The layer is Future-based. The only timer-like thing allowed is the
      // one-shot `.timeout(` deadline of ResilientRecommendationRepository.
      for (final f in files) {
        final src = f.readAsStringSync();
        for (final banned in [
          'Timer.periodic',
          'Timer(',
          'Stream.periodic',
          'Stream<',
          'StreamController',
          '.listen(',
          'Ticker',
          'while (true)',
          'while(true)',
        ]) {
          expect(src, isNot(contains(banned)), reason: '${f.path}: $banned');
        }
      }
    });

    test('the remote path makes one attempt: a single deadline, no loop', () {
      final src = File(
        'lib/data/recommendation/resilient_recommendation_repository.dart',
      ).readAsStringSync();
      for (final banned in ['for (', 'while (', 'do {']) {
        expect(src, isNot(contains(banned)), reason: banned);
      }
    });
  });

  test('ranking a full pool of 200 photographers is cheap', () async {
    final many = [
      for (var i = 0; i < 200; i++)
        fixturePhotographer(
          'p${i.toString().padLeft(3, '0')}',
          tomatoCount: i,
          score: 0.6 + (i % 20) / 50,
          lat: 10.7 + i / 1000,
          lng: 106.7,
        ),
    ];
    final availability = FakeAvailabilityLookup();
    final r = LocalRecommender(
      posts: FakePostRepository(),
      photographers: FakePhotographerRepository(many),
      availability: availability,
      clock: () => fixtureNow,
    );
    final watch = Stopwatch()..start();
    final page = await r.recommendPhotographers(
      RecommendationQuery(
        date: DateTime.utc(2026, 10, 12),
        geohash6: 'w3gvk1',
        limit: 50,
      ),
    );
    watch.stop();
    expect(page.items, hasLength(50));
    expect(
      watch.elapsedMilliseconds,
      lessThan(500),
      reason: 'ranking 200 candidates is a few ms',
    );
    expect(
      availability.requested.single.length,
      lessThanOrEqualTo(LocalRecommender.maxDatedCandidates),
    );
  });

  test(
    'the candidate pool is capped at 200 and pages at 50, even for limit 1000',
    () async {
      final many = [for (var i = 0; i < 300; i++) fixturePhotographer('q$i')];
      final spy = _SpyPhotographers(many);
      final r = LocalRecommender(
        posts: FakePostRepository([
          for (var i = 0; i < 80; i++)
            fixturePost('m$i', age: Duration(minutes: i + 1)),
        ]),
        photographers: spy,
        availability: FakeAvailabilityLookup(),
        clock: () => fixtureNow,
      );
      expect(LocalRecommender.candidatePool, lessThanOrEqualTo(200));
      expect(
        (await r.recommendPhotographers(const RecommendationQuery(limit: 1000)))
            .items
            .length,
        lessThanOrEqualTo(50),
      );
      expect(
        (await r.similar('q0', limit: 1000)).items.length,
        lessThanOrEqualTo(50),
      );
      expect(
        (await r.recommendPosts(const PostRecommendationQuery(limit: 1000)))
            .items
            .length,
        lessThanOrEqualTo(50),
      );
      expect(spy.limits, isNotEmpty);
      expect(spy.limits, everyElement(lessThanOrEqualTo(200)));
    },
  );
}
