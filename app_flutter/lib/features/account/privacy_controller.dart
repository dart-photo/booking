import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/account/account_providers.dart';
import 'package:photobooking/data/account/account_repository.dart';
import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/spot_walks/walk_consent.dart';
import 'package:photobooking/features/spot_walks/walk_collector.dart';

final privacyControllerProvider =
    NotifierProvider<PrivacyController, AsyncValue<void>>(
  PrivacyController.new,
);

class PrivacyController extends Notifier<AsyncValue<void>> {
  @override
  AsyncValue<void> build() {
    return const AsyncValue.data(null);
  }

  Future<void> setHidden(bool hidden) async {
    final uid = ref.read(authRepositoryProvider).currentUser?.uid;
    if (uid == null) return;
    final repo = ref.read(accountRepositoryProvider);
    state = const AsyncValue.loading();
    try {
      await repo.setHiddenFromDiscovery(uid, hidden);
      state = const AsyncValue.data(null);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// The walk switch off: recording stops at once, without the network, and
  /// the walks [uid] did not send are deleted from the phone.
  Future<void> stopWalks(String uid) async {
    final collector = ref.read(walkCollectorProvider.notifier);
    try {
      // `set` changes the state before its first await, so nothing is kept
      // from here on even while the disk is still busy.
      await Future.wait([
        ref.read(walkConsentProvider(uid).notifier).set(false),
        collector.drop(uid, everything: false),
      ]);
    } on Object catch (e) {
      // `SpotWalkHost` deletes what is left at the next start.
      debugPrint('stop walks: ${e.runtimeType}');
    }
  }

  Future<DataExport> requestExport() async {
    final repo = ref.read(accountRepositoryProvider);
    return repo.requestExport();
  }

  Future<Uri> downloadUrl(String path) async {
    final repo = ref.read(accountRepositoryProvider);
    return repo.exportDownloadUrl(path);
  }
}
