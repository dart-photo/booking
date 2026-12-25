import 'dart:async';

import 'package:photobooking/data/config/app_config.dart';

import 'support/test_config.dart' as cfg;

/// Every test file starts with the contract snapshot of `GET /v1/config` as
/// [AppConfig.current], so no test needs the network or its own setup (be#65).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  AppConfig.use(cfg.snapshotConfig());
  await testMain();
}
