// lib/features/spot_walks/walk_delete_sheet.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/http/api_client.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/features/spot_walks/walk_copy.dart';

/// S29.15-delete: asks, then deletes a walk kept on this phone ([local]) or
/// one the server has ([remote]). True when it is gone. A walk that reached the
/// map meanwhile stays: the sheet closes, a toast says why and [onPublished]
/// runs.
Future<bool> confirmDeleteWalk(
  BuildContext context,
  WidgetRef ref, {
  WalkItem? local,
  SpotWalk? remote,
  VoidCallback? onPublished,
}) async {
  assert((local == null) != (remote == null), 'exactly one walk');
  final l = context.l10n;
  final store = ref.read(walkStoreProvider);
  final walks = ref.read(spotWalksRepositoryProvider);
  final messenger = ScaffoldMessenger.of(context);
  var published = false;
  final confirmed = await showConfirmSheet(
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
        if (e.status != 409) rethrow;
        published = true;
      }
    },
  );
  if (!published) return confirmed;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(l.s2915_deletePublished)));
  onPublished?.call();
  return false;
}
