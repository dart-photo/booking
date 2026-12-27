import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/staff/staff_error.dart';

void main() {
  // One line per row of the error table of #444.
  final table = <(Object, StaffFailure)>[
    (const ApiException(403, 'mfa_required'), StaffFailure.locked),
    (const ApiException(401, 'mfa_required'), StaffFailure.locked),
    (
      const ApiException(401, ApiException.unauthenticated),
      StaffFailure.locked,
    ),
    (const ApiException(403, 'staff_forbidden'), StaffFailure.forbidden),
    (const ApiException(403, 'not_eligible'), StaffFailure.notEligible),
    (const ApiException(409, 'conflict'), StaffFailure.handledElsewhere),
    (const ApiException(404, 'not_found'), StaffFailure.handledElsewhere),
    (const ApiException(429, 'resource_exhausted'), StaffFailure.busy),
    (const ApiException(429, 'unknown'), StaffFailure.busy),
    (const ApiException(0, ApiException.network), StaffFailure.offline),
    (const SocketException('x'), StaffFailure.offline),
    (TimeoutException('x'), StaffFailure.offline),
    (const ApiException(500, 'internal'), StaffFailure.unknown),
    (const ApiException(400, 'invalid_argument'), StaffFailure.unknown),
    (const ApiException(200, ApiException.malformed), StaffFailure.unknown),
    (StateError('x'), StaffFailure.unknown),
  ];
  for (final (error, failure) in table) {
    test(
      '${error is ApiException ? error : error.runtimeType} is $failure',
      () {
        expect(staffFailureOf(error), failure);
      },
    );
  }
}
