// test/data/spot_walks/spot_walk_fixtures.dart

/// A row shaped like the contract's `SpotWalk` (invented values).
Map<String, Object?> spotWalkJson([Map<String, Object?> extra = const {}]) => {
  'id': 'w1',
  'clientId': 'c1',
  'kind': 'new_spot',
  'status': 'processing',
  'name': 'Vườn thử nghiệm',
  'targetSpotId': null,
  'reason': null,
  'existingSpotId': null,
  'spotId': null,
  'createdAt': '2026-12-22T03:00:00.000Z',
  'processedAt': null,
  'reward': null,
  ...extra,
};

/// A body shaped like the contract's `MyFeeRewards`.
Map<String, Object?> feeRewardsJson({
  int available = 1,
  int granted = 1,
  int cap = 3,
  bool active = true,
}) => {
  'available': available,
  'grantedThisMonth': granted,
  'monthlyCap': cap,
  'active': active,
  'items': <Object?>[],
};
