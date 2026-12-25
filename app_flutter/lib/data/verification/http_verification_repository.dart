// lib/data/verification/http_verification_repository.dart
import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/http/realtime_channel.dart';
import 'package:photobooking/data/http/watch_query.dart';
import 'package:photobooking/data/http/wire.dart';
import 'package:photobooking/data/payments/payment_instructions.dart';
import 'package:photobooking/data/payments/payments_repository.dart';
import 'package:photobooking/data/verification/verification.dart';
import 'package:photobooking/data/verification/verification_repository.dart';

/// `VerificationRepository` over the booking-be API (#53). The record is live
/// on `user:<uid>:verification` and keeps the document's shape (the API's
/// `business.docFileId` is read as `docPath`); refusals leave as
/// [VerificationError] with the server's code.
class HttpVerificationRepository implements VerificationRepository {
  HttpVerificationRepository(this._api, {this.channel});
  final ApiClient _api;

  /// Defaults to `RealtimeChannelHolder.current` (see `watchQuery`).
  final RealtimeChannel? channel;

  Future<Map<String, dynamic>> _send(Future<Object?> Function() run) async {
    try {
      final out = await run();
      return out is Map<String, dynamic> ? out : const {};
    } on ApiException catch (e) {
      throw VerificationError(e.code);
    }
  }

  Future<Map<String, dynamic>> _post(
    String step, [
    Map<String, Object?> body = const {},
    bool idempotent = false,
  ]) => _send(
    () => _api.post(
      ApiPaths.verification(step),
      body,
      idempotencyKey: idempotent ? newUlid() : null,
    ),
  );

  static String _string(Map<String, dynamic> d, String key) {
    final v = d[key];
    if (v is! String) throw VerificationError('bad_response:$key');
    return v;
  }

  /// The API record in the document's shape: the business document is its file id.
  static Map<String, dynamic>? _docOf(Object? view) {
    if (view is! Map<String, dynamic>) return null;
    final business = view['business'];
    if (business is! Map<String, dynamic>) return view;
    final b = Map<String, dynamic>.of(business)
      ..['docPath'] = business['docFileId'];
    b.remove('docFileId');
    return {...view, 'business': b};
  }

  @override
  Stream<Map<String, dynamic>?> watchRaw(String uid) => watchQuery(
    topics: ['user:$uid:verification'],
    channel: channel,
    fetch: () async => _docOf(
      (await _send(() => _api.get(ApiPaths.myVerification)))['verification'],
    ),
  );

  @override
  Future<void> confirmPhoneVerified() => _post('phone/confirm');

  @override
  Future<PaymentInstructions> startFee(
    PayMethod method, {
    bool renew = false,
  }) async {
    final d = await _post('fee', {
      'method': method.code,
      if (renew) 'renew': true,
    }, true);
    final inst = paymentInstructionsFrom(d);
    if (inst == null) {
      throw const VerificationError('bad_response:instructions');
    }
    return inst;
  }

  @override
  Future<PaymentCheck> checkFee() async {
    final d = await _post('fee/check');
    return PaymentCheck(
      paid: d['paid'] == true,
      instructions: paymentInstructionsFrom(d['instructions']),
    );
  }

  @override
  Future<IdentitySession> startIdentity(IdentityMethod method) async {
    final d = await _post('identity', {'method': method.code}, true);
    final redirect = d['redirectUrl'];
    return IdentitySession(
      sessionId: _string(d, 'sessionId'),
      redirectUrl: redirect is String ? redirect : null,
    );
  }

  @override
  Future<String> completeIdentity(String sessionId) async => _string(
    await _post('identity/complete', {'sessionId': sessionId}),
    'maskedName',
  );

  @override
  Future<void> acceptRules(String version) =>
      _post('rules', {'version': version});

  @override
  Future<void> submit() => _post('submit');

  @override
  Future<void> resubmit() => _post('resubmit');

  @override
  Future<TaxCodeInfo> lookupTaxCode(String taxCode) async {
    final d = await _send(() => _api.get(ApiPaths.taxCode(taxCode)));
    return TaxCodeInfo(
      name: _string(d, 'name'),
      address: d['address'] is String ? d['address'] as String : '',
      active: d['status'] == 'active',
      kind: d['kind'] is String ? d['kind'] as String : 'company',
    );
  }

  /// On the API the business document is an uploaded file (purpose `document`): [docPath] carries its file id.
  @override
  Future<BusinessStatus> submitBusiness({
    required String taxCode,
    String? docPath,
  }) async {
    if (docPath == null) throw const VerificationError('invalid_argument');
    final d = await _post('business', {
      'taxCode': taxCode,
      'docFileId': docPath,
    }, true);
    final view = d['verification'];
    final business = view is Map ? view['business'] : null;
    final status = BusinessStatus.fromCode(
      business is Map ? business['status'] : null,
    );
    if (status == null) throw const VerificationError('bad_response:status');
    return status;
  }
}
