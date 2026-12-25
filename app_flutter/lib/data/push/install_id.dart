// lib/data/push/install_id.dart
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

const _installKey = 'pushInstallId';

/// A random 16-hex install id kept in preferences (rules: 8-40 alphanumerics).
String installIdFrom(SharedPreferences prefs, {Random? random}) {
  final saved = prefs.getString(_installKey);
  if (saved != null && RegExp(r'^[A-Za-z0-9]{8,40}$').hasMatch(saved)) {
    return saved;
  }
  final r = random ?? Random.secure();
  final id = List.generate(16, (_) => r.nextInt(16).toRadixString(16)).join();
  prefs.setString(_installKey, id);
  return id;
}
