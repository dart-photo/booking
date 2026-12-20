import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:photobooking/data/config/app_config.dart';

/// The committed contract snapshot of booking-be `GET /v1/config`
/// (`test/data/contracts/config.json`), as decoded JSON.
Map<String, Object?> snapshotConfigJson() =>
    jsonDecode(File('test/data/contracts/config.json').readAsStringSync())
        as Map<String, Object?>;

/// [snapshotConfigJson] parsed.
AppConfig snapshotConfig() => AppConfig.fromJson(snapshotConfigJson());

/// Uses the snapshot with [edit] applied to its JSON for the current test
/// (tests that need other values than the server's); the snapshot comes back
/// after the test.
AppConfig useEditedConfig(void Function(Map<String, Object?> json) edit) {
  final json = snapshotConfigJson();
  edit(json);
  final config = AppConfig.fromJson(json);
  final previous = AppConfig.isLoaded ? AppConfig.current : null;
  AppConfig.use(config);
  addTearDown(() {
    if (previous == null) {
      AppConfig.debugReset();
    } else {
      AppConfig.use(previous);
    }
  });
  return config;
}
