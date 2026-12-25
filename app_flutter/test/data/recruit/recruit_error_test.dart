
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/recruit/recruit_post.dart';

void main() {
  test('every server code maps to its RecruitErrorCode; unknown → unknown; '
      'a SocketException is network', () {
    const table = {
      'not_accepting_orders': RecruitErrorCode.notAcceptingOrders,
      'invalid_argument': RecruitErrorCode.invalidArgument,
      'limit_exceeded': RecruitErrorCode.limitExceeded,
      'rate_limited': RecruitErrorCode.rateLimited,
      'recruit_blocked': RecruitErrorCode.recruitBlocked,
      'deadline_passed': RecruitErrorCode.deadlinePassed,
      'conflict': RecruitErrorCode.conflict,
      'membership_conflict': RecruitErrorCode.membershipConflict,
      'cooldown': RecruitErrorCode.cooldown,
      'studio_full': RecruitErrorCode.studioFull,
      'collab_full': RecruitErrorCode.collabFull,
      'member_busy': RecruitErrorCode.memberBusy,
      'day_taken': RecruitErrorCode.dayTaken,
      'not_found': RecruitErrorCode.notFound,
      'permission_denied': RecruitErrorCode.permissionDenied,
      'not_eligible': RecruitErrorCode.notEligible,
      'blocked': RecruitErrorCode.blocked,
    };
    for (final e in table.entries) {
      expect(recruitErrorCodeFrom(e.key), e.value, reason: e.key);
    }
    expect(recruitErrorCodeFrom('something_new'), RecruitErrorCode.unknown);
    expect(
      recruitErrorOf(const SocketException('no route')).code,
      RecruitErrorCode.network,
    );
    expect(recruitErrorOf(StateError('x')).code, RecruitErrorCode.unknown);
  });

  test('a RecruitError passes through unchanged', () {
    const e = RecruitError(RecruitErrorCode.collabFull);
    expect(identical(recruitErrorOf(e), e), isTrue);
  });
}
