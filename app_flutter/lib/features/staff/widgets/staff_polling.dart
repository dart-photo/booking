// lib/features/staff/widgets/staff_polling.dart
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:photobooking/data/clock/clock.dart';

/// Reads the screen's data again every [pollEvery] while the user sees it:
/// not in the background and not under another page.
mixin StaffPolling<W extends ConsumerStatefulWidget> on ConsumerState<W> {
  Duration get pollEvery;

  /// When the data on screen was read (UTC), null before the first answer.
  DateTime? get lastReadAt;

  /// Reads once. Must not throw.
  Future<void> poll();

  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _foreground = true;
  bool _uncovered = false;
  bool _polling = false;

  bool get _active => _foreground && _uncovered;

  @override
  void initState() {
    super.initState();
    _foreground = switch (WidgetsBinding.instance.lifecycleState) {
      AppLifecycleState.hidden ||
      AppLifecycleState.paused ||
      AppLifecycleState.detached => false,
      _ => true,
    };
    _lifecycle = AppLifecycleListener(
      onHide: () => _update(() => _foreground = false),
      onShow: () => _update(() => _foreground = true),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The navigator turns tickers off under an opaque page.
    final uncovered = TickerMode.valuesOf(context).enabled;
    if (uncovered != _uncovered) _update(() => _uncovered = uncovered);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _update(VoidCallback change) {
    final was = _active;
    change();
    if (_active == was) return;
    _timer?.cancel();
    if (!_active) return;
    // Reading changes providers, which a build may not do.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _active) _resume();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Back on screen: reads at once when the data is old enough, else when it
  /// will be.
  void _resume() {
    final readAt = lastReadAt;
    final left = readAt == null
        ? Duration.zero
        : pollEvery - ref.read(clockProvider)().difference(readAt);
    if (left <= Duration.zero) {
      unawaited(_run());
    } else {
      // The phone's clock may have been set back.
      _arm(left < pollEvery ? left : pollEvery);
    }
  }

  void _arm(Duration after) {
    _timer?.cancel();
    if (_active) _timer = Timer(after, () => unawaited(_run()));
  }

  /// The next read is [pollEvery] after this one ends.
  Future<void> _run() async {
    _timer?.cancel();
    if (_polling) return;
    _polling = true;
    await poll();
    _polling = false;
    if (mounted) _arm(pollEvery);
  }
}
