// lib/data/jobs/job_wire.dart
//
// JSON of the booking-be job contract (#57, `api/schemas/jobs.yaml`) to and
// from the job models. Times are ISO-8601 UTC, money integer VND, days
// `YYYY-MM-DD`. A reference photo is `{ fileId, url }` on the wire; the model
// keeps the file id in `JobReference.path`. A quote and an invite are keyed by
// the photographer (`id` = `photographerId`). The models carry no Firestore
// type; the Firestore reading lives in `firestore_job_mapping.dart`.
import 'package:photobooking/core/payments.dart';
import 'package:photobooking/data/booking/booking_checkout.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/wire.dart' show checkoutFromJson;
import 'package:photobooking/data/jobs/job.dart';
import 'package:photobooking/data/jobs/job_draft.dart';
import 'package:photobooking/data/jobs/quote.dart';
import 'package:photobooking/data/jobs/quote_draft.dart';

Never _malformed() => throw const ApiException(200, ApiException.malformed);

Map<String, dynamic> _map(Object? json) =>
    json is Map<String, dynamic> ? json : _malformed();

String _req(Map<String, dynamic> m, String k) {
  final v = m[k];
  return v is String && v.isNotEmpty ? v : _malformed();
}

DateTime? _time(Object? v) =>
    v is String ? DateTime.tryParse(v)?.toUtc() : null;

DateTime _reqTime(Map<String, dynamic> m, String k) =>
    _time(m[k]) ?? _malformed();

T? _opt<T>(Object? v, T Function(Map<String, dynamic>) parse) =>
    v is Map<String, dynamic> ? parse(v) : null;

List<T> _rows<T>(Object? v, T Function(Map<String, dynamic>) parse) => [
  if (v is List)
    for (final r in v)
      if (r is Map<String, dynamic>) parse(r),
];

/// A `Job` of the contract.
Job jobFromJson(Object? json) {
  final m = _map(json);
  final createdAt = _reqTime(m, 'createdAt');
  return Job(
    id: _req(m, 'id'),
    customerId: m['customerId'] as String? ?? '',
    customer:
        _opt(m['customer'], JobCustomer.fromJson) ?? const JobCustomer(name: ''),
    specialtyId: m['specialtyId'] as String? ?? '',
    title: m['title'] as String? ?? '',
    description: m['description'] as String? ?? '',
    references: _rows(
      m['references'],
      (r) => JobReference(
        url: r['url'] as String? ?? '',
        path: r['fileId'] as String? ?? '',
      ),
    ),
    schedule:
        _opt(m['schedule'], JobSchedule.fromJson) ??
        const JobSchedule(kind: ScheduleKind.fixed, durationMinutes: 60),
    dayFrom: m['dayFrom'] as String? ?? '',
    dayTo: m['dayTo'] as String? ?? '',
    area:
        _opt(m['area'], JobArea.fromJson) ??
        const JobArea(
          areaId: '',
          name: '',
          city: '',
          cityKey: '',
          lat: 0.0,
          lng: 0.0,
          geohash5: '',
        ),
    budget: _opt(m['budget'], JobBudget.fromJson),
    wants: _opt(m['wants'], JobWants.fromJson) ?? const JobWants(),
    allowedProviders: AllowedProviders.fromCode(m['allowedProviders'] as String?),
    quoteDeadline: _reqTime(m, 'quoteDeadline'),
    extended: m['extended'] == true,
    status: JobStatus.fromCode(m['status'] as String?),
    quoteCount: (m['quoteCount'] as num?)?.toInt() ?? 0,
    newQuoteCount: (m['newQuoteCount'] as num?)?.toInt() ?? 0,
    viewCount: (m['viewCount'] as num?)?.toInt() ?? 0,
    inviteCount: (m['inviteCount'] as num?)?.toInt() ?? 0,
    matchCount: (m['matchCount'] as num?)?.toInt() ?? 0,
    recentQuoters: _rows(m['recentQuoters'], RecentQuoter.fromJson),
    awardedQuoteId: m['awardedQuoteId'] as String?,
    bookingId: m['bookingId'] as String?,
    awardedTo: _opt(m['awardedTo'], AwardedTo.fromJson),
    checkout: _opt(m['checkout'], JobCheckout.fromJson),
    closedAt: _time(m['closedAt']),
    quotesSeenAt: _time(m['quotesSeenAt']),
    version: (m['version'] as num?)?.toInt() ?? 1,
    createdAt: createdAt,
    updatedAt: _time(m['updatedAt']) ?? createdAt,
  );
}

/// A `Quote` of the contract; its id is the photographer's.
Quote quoteFromJson(Object? json) {
  final m = _map(json);
  final photographerId = _req(m, 'photographerId');
  final createdAt = _reqTime(m, 'createdAt');
  return Quote(
    id: photographerId,
    jobId: _req(m, 'jobId'),
    photographerId: photographerId,
    customerId: m['customerId'] as String? ?? '',
    jobTitle: m['jobTitle'] as String? ?? '',
    photographer:
        _opt(m['photographer'], QuoteProvider.fromJson) ??
        const QuoteProvider(name: '', providerType: ProviderType.individual),
    basedOnServiceId: m['basedOnServiceId'] as String?,
    terms:
        _opt(m['terms'], QuoteTerms.fromJson) ??
        const QuoteTerms(price: 0, durationMinutes: 60),
    milestoneAmounts:
        _opt(m['milestoneAmounts'], QuoteMilestoneAmounts.fromJson) ??
        const QuoteMilestoneAmounts(shoot: 0, delivery: 0),
    proposal:
        _opt(m['proposal'], QuoteProposal.fromJson) ??
        const QuoteProposal(day: '', start: '', end: ''),
    message: m['message'] as String? ?? '',
    albumId: m['albumId'] as String?,
    album: _opt(m['album'], QuoteAlbum.fromJson),
    invited: m['invited'] == true,
    fit: (m['fit'] as num?)?.toInt() ?? 0,
    status: QuoteStatus.fromCode(m['status'] as String?),
    notSelectedReason: m['notSelectedReason'] as String?,
    autoWithdrawn: m['autoWithdrawn'] == true,
    declineReason: m['declineReason'] as String?,
    bookingId: m['bookingId'] as String?,
    withdrawnAt: _time(m['withdrawnAt']),
    version: (m['version'] as num?)?.toInt() ?? 1,
    createdAt: createdAt,
    updatedAt: _time(m['updatedAt']) ?? createdAt,
  );
}

/// A `JobInvite` of the contract; its id is the photographer's.
JobInvite jobInviteFromJson(Object? json) {
  final m = _map(json);
  final photographerId = _req(m, 'photographerId');
  return JobInvite(
    id: photographerId,
    jobId: _req(m, 'jobId'),
    photographerId: photographerId,
    customerId: m['customerId'] as String? ?? '',
    fit: (m['fit'] as num?)?.toInt() ?? 0,
    jobStatus: m['jobStatus'] as String? ?? 'open',
    createdAt: _reqTime(m, 'createdAt'),
    seenAt: _time(m['seenAt']),
  );
}

/// An `OpenJobItem` of the contract. `myQuote` is not carried: the model has
/// no place for it, and a quote is read through `myQuote`/`watchMyQuote`.
OpenJobItem openJobItemFromJson(Object? json) {
  final m = _map(json);
  return OpenJobItem(
    job: jobFromJson(m['job']),
    fit: (m['fit'] as num?)?.toInt(),
    invited: m['invited'] == true,
    locked: m['locked'] == true,
  );
}

/// Body of `createJob` (`create`) and `updateJob`. A reference goes by its file
/// id (`JobReference.path` holds it for this adapter); an update leaves the
/// deadline out (it cannot change it).
Map<String, Object?> jobBody(JobDraft d, {required bool create}) => {
  'specialtyId': d.specialtyId,
  'title': d.title,
  'description': d.description,
  'referenceFileIds': [for (final r in d.references) r.path],
  'schedule': d.schedule.toJson(),
  'area': d.area.toJson(),
  'budget': d.budget?.toJson(),
  'wants': d.wants.toJson(),
  'allowedProviders': d.allowedProviders.code,
  if (create) 'deadlineDays': d.deadlineDays,
};

/// Body of `submitQuote`; the job is in the path.
Map<String, Object?> quoteBody(QuoteDraft d) => {
  'price': d.price,
  'editedCount': d.editedCount,
  'deliveryDays': d.deliveryDays,
  'revisions': d.revisions,
  'message': d.message,
  'albumId': ?d.albumId,
  'basedOnServiceId': ?d.basedOnServiceId,
  if (d.proposal != null)
    'proposal': {'day': d.proposal!.day, 'start': d.proposal!.start},
};

/// Body of `acceptQuote`.
Map<String, Object?> acceptQuoteBody({
  required String placeName,
  String? note,
  required PayMethod method,
}) => {
  'place': {'name': placeName},
  'note': ?note,
  'method': method.code,
};

/// The `AcceptQuoteResult`: the booking draft and its checkout.
({String bookingId, BookingCheckout checkout}) acceptQuoteResultFromJson(
  Object? json,
) {
  final m = _map(json);
  return (bookingId: _req(m, 'bookingId'), checkout: checkoutFromJson(m['checkout']));
}
