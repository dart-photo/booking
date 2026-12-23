// test/data/http/studio_cluster_samples.dart
//
// Contract-shaped JSON of the studio, collab, recruit, organizer and spot
// schedule schemas (booking-be api/schemas/booking.yaml): every required field
// present, optional ones left out unless a test sets them.

Map<String, Object?> relationJson({
  String id = 'cuc_1',
  String status = 'invited',
  String initiatedBy = 'studio',
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'studioId': 'cuc',
  'memberId': 'an',
  'status': status,
  'initiatedBy': initiatedBy,
  'createdAt': '2026-12-01T03:00:00.000Z',
  'expiresAt': '2026-12-08T03:00:00.000Z',
  'respondedAt': null,
  'joinedAt': null,
  'endedAt': null,
  'endedBy': null,
  'studioName': 'Cúc Studio',
  'studioAvatarUrl': null,
  'memberName': 'An',
  'memberAvatarUrl': null,
  ...extra,
};

Map<String, Object?> candidateJson({
  String uid = 'an',
  String state = 'invitable',
  Map<String, Object?> extra = const {},
}) => {
  'uid': uid,
  'name': 'An',
  'avatarUrl': null,
  'verified': true,
  'tomatoPct': 90,
  'areaLabel': null,
  'state': state,
  ...extra,
};

Map<String, Object?> assignmentOptionJson({
  String uid = 'an',
  String state = 'free',
}) => {
  'uid': uid,
  'name': 'An',
  'avatarUrl': null,
  'tomatoPct': null,
  'reviewCount': 3,
  'state': state,
  'busyStart': null,
  'busyEnd': null,
};

Map<String, Object?> collaborationJson({
  String id = 'cuc_dung',
  String status = 'active',
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'studioId': 'cuc',
  'collaboratorId': 'dung',
  'studio': {'name': 'Cúc Studio', 'avatarUrl': null},
  'collaborator': {'name': 'Dũng', 'avatarUrl': 'https://x.test/d.jpg'},
  'status': status,
  'initiatedBy': 'studio',
  'defaultFee': 600000,
  'termsAcceptedAt': '2026-11-20T03:00:00.000Z',
  'createdAt': '2026-11-20T03:00:00.000Z',
  'expiresAt': '2026-11-27T03:00:00.000Z',
  'activeAt': '2026-11-21T03:00:00.000Z',
  'endedAt': null,
  'endedBy': null,
  'updatedAt': '2026-11-21T03:00:00.000Z',
  ...extra,
};

Map<String, Object?> collabJobJson({
  String bookingId = 'b1',
  String offerStatus = 'pending',
  String payStatus = 'none',
  Map<String, Object?> pay = const {},
  Map<String, Object?> extra = const {},
}) => {
  'bookingId': bookingId,
  'studioId': 'cuc',
  'collaboratorId': 'dung',
  'studioName': 'Cúc Studio',
  'collaboratorName': 'Dũng',
  'shoot': {
    'day': '2026-12-10',
    'start': '09:00',
    'end': '11:00',
    'serviceName': 'Cưới',
    'placeName': 'Hồ Gươm',
  },
  'shootEndsAt': '2026-12-10T04:00:00.000Z',
  'agreedFee': 600000,
  'offerStatus': offerStatus,
  'offerAt': '2026-12-01T03:00:00.000Z',
  'offerExpiresAt': '2026-12-02T03:00:00.000Z',
  'acceptedAt': null,
  'declinedAt': null,
  'closedAt': null,
  'payStatus': payStatus,
  'pay': {
    'amount': 600000,
    'dueAt': null,
    'paidOn': null,
    'method': null,
    'reportedAt': null,
    'receivedAt': null,
    'disputedAt': null,
    ...pay,
  },
  ...extra,
};

Map<String, Object?> recruitPostJson({
  String id = 'p1',
  String status = 'open',
  Map<String, Object?> feeHint = const {'type': 'per_shoot', 'amount': 800000},
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'studioId': 'cuc',
  'studio': {'name': 'Cúc Studio', 'avatarUrl': null, 'businessVerified': true},
  'kind': 'collaborator',
  'title': 'Tuyển CTV chụp cưới',
  'specialties': ['wedding', 'family'],
  'areas': ['hcm'],
  'frequency': 'weekly',
  'feeHint': feeHint,
  'requirements': 'Có máy ảnh riêng',
  'status': status,
  'renewed': false,
  'applicationCount': 1,
  'createdAt': '2026-12-01T03:00:00.000Z',
  'updatedAt': '2026-12-01T03:00:00.000Z',
  'expiresAt': '2026-12-31T03:00:00.000Z',
  'closedAt': null,
  ...extra,
};

Map<String, Object?> recruitApplicationJson({
  String status = 'applied',
  Map<String, Object?> extra = const {},
}) => {
  'id': 'p1_hoa',
  'postId': 'p1',
  'studioId': 'cuc',
  'applicantId': 'hoa',
  'kind': 'collaborator',
  'postTitle': 'Tuyển CTV chụp cưới',
  'applicant': {'name': 'Hòa', 'avatarUrl': null},
  'status': status,
  'message': 'Em có 3 năm kinh nghiệm',
  'samplePostIds': ['s1'],
  'termsAcceptedAt': null,
  'createdAt': '2026-12-02T03:00:00.000Z',
  'expiresAt': '2026-12-16T03:00:00.000Z',
  'respondedAt': null,
  ...extra,
};

Map<String, Object?> recruitCountersJson({Map<String, Object?> extra = const {}}) => {
  'openPostCount': 2,
  'activeCollabCount': 1,
  'pendingInviteCount': 0,
  'openApplicationCount': 4,
  'postActionsLeft': 3,
  'collabActionsLeft': 10,
  'applyActionsLeft': 1,
  'recruitBlockedUntil': null,
  ...extra,
};

Map<String, Object?> providerFactsJson({Map<String, Object?> extra = const {}}) => {
  'uid': 'cuc',
  'role': 'photographer',
  'providerType': 'studio',
  'acceptsOrders': true,
  'businessVerified': true,
  'name': 'Cúc Studio',
  'avatarUrl': null,
  'studioId': null,
  ...extra,
};

Map<String, Object?> organizerJson({Map<String, Object?> extra = const {}}) => {
  'id': 'org1',
  'name': 'Bãi đá',
  'bio': '',
  'avatarUrl': null,
  'status': 'active',
  'phoneVerified': true,
  'businessVerified': false,
  'payoutAccountOk': false,
  'canSell': false,
  'managedSpotIds': <String>[],
  'createdAt': '2026-12-01T03:00:00.000Z',
  'updatedAt': '2026-12-01T03:00:00.000Z',
  ...extra,
};

Map<String, Object?> organizerPublicJson() => {
  'id': 'org1',
  'name': 'Bãi đá',
  'bio': 'Bãi đá sông Hồng',
  'avatarUrl': null,
  'businessVerified': true,
  'managedSpotIds': ['s1'],
};

Map<String, Object?> gateStaffJson({
  String status = 'invited',
  Map<String, Object?> extra = const {},
}) => {
  'staffUid': 'gate1',
  'status': status,
  'invitedAt': '2026-12-01T03:00:00.000Z',
  'respondedAt': null,
  ...extra,
};

Map<String, Object?> spotClaimJson({Map<String, Object?> extra = const {}}) => {
  'id': 'c1',
  'spotId': 's1',
  'proposal': null,
  'organizerId': 'org1',
  'status': 'pending',
  'proofFileIds': ['f1', 'f2'],
  'note': 'Tôi quản lý bãi',
  'reason': null,
  'createdAt': '2026-12-01T03:00:00.000Z',
  'reviewedAt': null,
  ...extra,
};

Map<String, Object?> residentJson({Map<String, Object?> extra = const {}}) => {
  'providerId': 'an',
  'waivesProvider': true,
  'waivesGuests': false,
  'maxGuests': null,
  'validUntil': null,
  'addedAt': '2026-12-01T03:00:00.000Z',
  ...extra,
};

Map<String, Object?> entryEventJson({Map<String, Object?> extra = const {}}) => {
  'eventId': 'e1',
  'title': 'Vé vào cửa',
  'status': 'open',
  'startAt': '2026-11-30T17:00:00.000Z',
  'endAt': '2027-01-31T17:00:00.000Z',
  'openHours': {'start': '06:00', 'end': '18:00'},
  'dailyCapacity': 50,
  'closedWeekdays': [1],
  'closedDays': ['2026-12-25'],
  'ticketTypes': [
    {'id': 'adult', 'name': 'Người lớn', 'price': 70000},
  ],
  ...extra,
};

Map<String, Object?> scheduleJson({
  String id = 'sc1',
  String status = 'open',
  Map<String, Object?> extra = const {},
}) => {
  'id': id,
  'providerId': 'an',
  'assigneeId': null,
  'spotId': 's1',
  'days': ['2026-12-12', '2026-12-13'],
  'window': {'start': '06:00', 'end': '09:00'},
  'serviceIds': ['svc1'],
  'priceFrom': 500000,
  'fixedSpot': true,
  'status': status,
  'createdAt': '2026-12-01T03:00:00.000Z',
  'updatedAt': '2026-12-01T03:00:00.000Z',
  ...extra,
};

Map<String, Object?> slotOfferJson({
  String id = 'of1',
  String status = 'open',
}) => {
  'id': id,
  'providerId': 'an',
  'scheduleId': 'sc1',
  'spotId': 's1',
  'name': 'Gói 30 phút',
  'price': 400000,
  'slotMinutes': 30,
  'gapMinutes': 10,
  'photoCount': 20,
  'editedCount': 5,
  'deliveryDays': 3,
  'status': status,
  'createdAt': '2026-12-01T03:00:00.000Z',
  'updatedAt': '2026-12-01T03:00:00.000Z',
};

Map<String, Object?> spotDayJson() => {
  'scheduleId': 'sc1',
  'spotId': 's1',
  'providerId': 'an',
  'day': '2026-12-12',
  'taken': [
    {'start': '06:00', 'end': '06:30', 'offerId': 'of1'},
    {'start': '07:00', 'end': '07:30'},
  ],
  'updatedAt': '2026-12-01T03:00:00.000Z',
};

/// A studio booking waiting for an assignee, deadline 2026-12-09 02:00Z.
Map<String, Object?> studioBookingJson() => {
  'id': 'b1',
  'customerId': 'u1',
  'photographerId': 'cuc',
  'serviceId': 's1',
  'serviceSnapshot': {'name': 'Gói', 'price': 1000000, 'durationMinutes': 60},
  'day': '2026-12-10',
  'start': '09:00',
  'end': '10:00',
  'place': {'name': 'Hồ Gươm'},
  'status': 'accepted',
  'deposit': 1000000,
  'remaining': 0,
  'version': 1,
  'createdAt': '2026-12-01T02:00:00.000Z',
  'updatedAt': '2026-12-01T02:00:00.000Z',
  'isStudio': true,
  'assignStatus': 'unassigned',
  'assignDeadline': '2026-12-09T02:00:00.000Z',
  'assignments': <Object?>[],
};
