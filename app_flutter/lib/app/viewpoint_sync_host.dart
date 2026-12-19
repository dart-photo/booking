// lib/app/viewpoint_sync_host.dart
import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/auth/auth_providers.dart';
import 'package:photobooking/data/viewpoints/queue/queue_providers.dart';
import 'package:photobooking/data/viewpoints/staff_access.dart';
import 'package:photobooking/data/viewpoints/viewpoint_providers.dart';

/// Runs the viewpoint offline queue (S29, #362) while the app is open: starts
/// the sync engine for a signed-in collector, stops it for anyone else and
/// feeds it the app resumes. Under the `ProviderScope`, above the app.
///
/// On the Firebase backend (slice off) it reads nothing and does nothing.
class ViewpointSyncHost extends ConsumerStatefulWidget {
  const ViewpointSyncHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ViewpointSyncHost> createState() => _ViewpointSyncHostState();
}

class _ViewpointSyncHostState extends ConsumerState<ViewpointSyncHost> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (ref.read(viewpointsEnabledProvider)) {
          ref.read(appResumeSignalProvider).resumed();
        }
      },
    );
    // Answers none at once while the slice is off, so nothing else is read.
    ref.listenManual(staffAccessProvider, (_, next) {
      // After an account switch the value is still the previous user's.
      if (staffAccessPending(next, ref.read(authStateProvider).value?.uid)) {
        return;
      }
      _apply(next.value);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _apply(StaffAccess? access) {
    if (!ref.read(viewpointsEnabledProvider)) return;
    final engine = ref.read(viewpointSyncEngineProvider);
    final uid = ref.read(authStateProvider).value?.uid;
    if (access == null) return;
    if (uid == null) {
      engine.stop();
      return;
    }
    switch (access.kind) {
      case StaffAccessKind.staff:
        // A fresh role answer: items that paused for auth, a second factor or
        // a lost role try again (a refusal pauses them once more).
        engine.start(uid);
        unawaited(engine.resume(uid));
      case StaffAccessKind.needsSecondFactor:
        // The server answers `mfa_required`, which pauses the queue as
        // `pausedMfa` until the step-up (S29.10 shows it).
        engine.start(uid);
      case StaffAccessKind.enrolTotp || StaffAccessKind.none:
        engine.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
