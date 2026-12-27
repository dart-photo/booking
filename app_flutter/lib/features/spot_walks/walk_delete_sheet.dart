// lib/features/spot_walks/walk_delete_sheet.dart
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/features/spot_walks/walk_copy.dart';

/// S29.15-delete: asks, then deletes a walk kept on this phone ([local]) or
/// one the server has ([remote]). True when it is gone.
Future<bool> confirmDeleteWalk(
  BuildContext context,
  WidgetRef ref, {
  WalkItem? local,
  SpotWalk? remote,
}) {
  assert((local == null) != (remote == null), 'exactly one walk');
  final l = context.l10n;
  final store = ref.read(walkStoreProvider);
  final walks = ref.read(spotWalksRepositoryProvider);
  return showConfirmSheet(
    context,
    title: l.s2915_deleteTitle,
    body: local == null
        ? l.s2915_deleteSent
        : l.s2915_deleteLocal(walkLength(local.lengthM)),
    confirmLabel: l.s2915_deleteGo,
    keepLabel: l.s2915_deleteKeep,
    onConfirm: () async {
      if (local != null) return store.remove(local.clientId);
      try {
        await walks.delete(remote!.id);
      } on ApiException catch (e) {
        if (e.status == 404) return; // Deleted already.
        if (e.status == 409) {
          throw _WalkDeleteRefused(l.s2915_deletePublished);
        }
        rethrow;
      }
    },
  );
}

class _WalkDeleteRefused implements UserFacingError {
  const _WalkDeleteRefused(this.userMessage);

  @override
  final String userMessage;
}
