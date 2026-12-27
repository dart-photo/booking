// lib/features/spot_walks/walk_send.dart
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/core/core.dart';
import 'package:photobooking/data/spot_walks/queue/walk_item.dart';
import 'package:photobooking/data/spot_walks/spot_walk_providers.dart';
import 'package:photobooking/data/user/user_contact_providers.dart';
import 'package:photobooking/features/contact/add_phone_screen.dart';

/// How long "Gửi" waits to learn whether the user has a phone number.
const _contactWait = Duration(seconds: 3);

/// Queues [item], asking for a phone number first (S04.05) when the user has
/// none, and says so in a toast. True once it is queued.
Future<bool> sendWithPhone(
  BuildContext context,
  WidgetRef ref,
  WalkItem item,
) async {
  final engine = ref.read(walkSyncEngineProvider);
  if (!await _hasPhone(ref)) {
    if (!context.mounted) return false;
    if (await showAddPhoneSheet(context) != true) return false;
  }
  if (!context.mounted) return false;
  final l = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  void say(String text) => messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  try {
    await engine.sendWalk(item);
  } on ArgumentError {
    say(l.s2915_tooShort);
    return false;
  } on FileSystemException {
    say(l.errorGeneric);
    return false;
  }
  say(l.s2915_sent);
  return true;
}

/// Only a certain "no" stops the send: without a network the walk waits in
/// the queue, and the server asks for the number again if it has to.
Future<bool> _hasPhone(WidgetRef ref) async {
  // The provider is autoDispose: hold it while we wait.
  final hold = ref.listenManual(currentContactProvider, (_, _) {});
  try {
    return await ref
            .read(currentContactProvider.future)
            .timeout(_contactWait) !=
        null;
  } on Object {
    return true;
  } finally {
    hold.close();
  }
}
