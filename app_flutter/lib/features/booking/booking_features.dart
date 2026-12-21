import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart'
    show AppLifecycleListener, AppLifecycleState, WidgetsBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:photobooking/data/clock/clock.dart';

@immutable
class BookingFeatures {
  const BookingFeatures({
    required this.chat,
    required this.reschedule,
    required this.review,
    this.lateCancel = true,
  });

  final bool chat;
  final bool reschedule;
  final bool review;

  /// Offer the late-delivery cancel (S05.08). Both backends serve it (the API
  /// since be#55: `POST /v1/bookings/{id}/delivery/cancel-late`).
  final bool lateCancel;
}

final bookingFeaturesProvider = Provider<BookingFeatures>(
  (ref) => const BookingFeatures(
    chat: true,
    reschedule: true,
    review: true,
  ),
);

/// "Now" that re-emits every [period]; widgets showing time-dependent text watch it.
///
/// The timer stops while the app is hidden (for example while the customer
/// pays in the bank app over S04.04's countdown) and one fresh "now" is
/// emitted on return, so no screen wakes the CPU every second from the
/// background (#79, `docs/testing/battery-and-performance.md`).
final nowTickerProvider = StreamProvider.autoDispose.family<DateTime, Duration>(
  (ref, period) {
    final now = ref.watch(clockProvider);
    final controller = StreamController<DateTime>();
    Timer? timer;
    void start() {
      timer?.cancel();
      controller.add(now());
      timer = Timer.periodic(period, (_) => controller.add(now()));
    }

    void stop() {
      timer?.cancel();
      timer = null;
    }

    final lifecycle = AppLifecycleListener(onHide: stop, onShow: start);
    switch (WidgetsBinding.instance.lifecycleState) {
      case AppLifecycleState.hidden ||
          AppLifecycleState.paused ||
          AppLifecycleState.detached:
        controller.add(now());
      case _:
        start();
    }
    ref.onDispose(() {
      stop();
      lifecycle.dispose();
      unawaited(controller.close());
    });
    return controller.stream;
  },
);
