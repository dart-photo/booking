// lib/data/http/recruit_errors.dart
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/recruit/recruit_post.dart';

/// The [RecruitError] of a failed API call (shared by the recruit and collab
/// repositories): the server code (`limit_exceeded` for the 3 open posts,
/// `rate_limited` for the daily quotas, …) and the blamed field; a dropped
/// connection is `network`, an answer the app cannot read is `unknown`.
RecruitError recruitErrorOfApi(ApiException e) => switch (e.code) {
  ApiException.network => const RecruitError(RecruitErrorCode.network),
  ApiException.malformed => const RecruitError(RecruitErrorCode.unknown),
  final code => RecruitError(recruitErrorCodeFrom(code), field: e.field),
};
