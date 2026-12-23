// S09.04 (#436): confirm a web dashboard sign-in from a scanned QR. Scans the
// session (preview), lets the user pick one of three numbers, approves it or
// rejects it ("Không phải tôi"). A wrong number rejects the session on the
// server, so a mismatch is final: there is no second guess.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:photobooking/data/qr_login/qr_login.dart';
import 'package:photobooking/data/qr_login/qr_login_providers.dart';

enum WebLoginPhase { loading, ready, submitting, done, rejected, failed }

@immutable
class WebLoginState {
  const WebLoginState({
    this.phase = WebLoginPhase.loading,
    this.preview,
    this.picked,
    this.error,
  });

  final WebLoginPhase phase;
  final QrLoginPreview? preview;

  /// The number the user picked, one of `preview.matchChoices`.
  final String? picked;
  final QrLoginErrorCode? error;

  bool get canConfirm => phase == WebLoginPhase.ready && picked != null;

  WebLoginState copyWith({
    WebLoginPhase? phase,
    QrLoginPreview? preview,
    String? picked,
    QrLoginErrorCode? error,
  }) => WebLoginState(
    phase: phase ?? this.phase,
    preview: preview ?? this.preview,
    picked: picked ?? this.picked,
    error: error ?? this.error,
  );
}

final webLoginControllerProvider = NotifierProvider.autoDispose
    .family<WebLoginController, WebLoginState, QrLoginPayload>(
      WebLoginController.new,
    );

class WebLoginController extends Notifier<WebLoginState> {
  WebLoginController(this.payload);

  final QrLoginPayload payload;

  @override
  WebLoginState build() {
    // After build, so the first state is `loading`.
    Future.microtask(_scan);
    return const WebLoginState();
  }

  Future<void> _scan() async {
    try {
      final preview = await ref.read(qrLoginRepositoryProvider).scan(payload);
      if (!ref.mounted) return;
      state = WebLoginState(phase: WebLoginPhase.ready, preview: preview);
    } catch (e) {
      if (!ref.mounted) return;
      state = WebLoginState(phase: WebLoginPhase.failed, error: _codeOf(e));
    }
  }

  /// "Thử lại" after an offline scan.
  Future<void> retry() async {
    if (state.phase != WebLoginPhase.failed ||
        state.error != QrLoginErrorCode.network ||
        state.preview != null) {
      return;
    }
    state = const WebLoginState();
    await _scan();
  }

  void pick(String code) {
    final p = state.preview;
    if (state.phase != WebLoginPhase.ready || p == null) return;
    if (!p.matchChoices.contains(code)) return;
    state = state.copyWith(picked: code);
  }

  /// Approves with the picked number; one call in flight at a time.
  Future<void> confirm() async {
    final code = state.picked;
    if (!state.canConfirm || code == null) return;
    state = state.copyWith(phase: WebLoginPhase.submitting);
    try {
      await ref.read(qrLoginRepositoryProvider).approve(payload, code);
      if (!ref.mounted) return;
      state = state.copyWith(phase: WebLoginPhase.done);
      try {
        await HapticFeedback.lightImpact();
      } catch (_) {}
    } catch (e) {
      if (!ref.mounted) return;
      final error = _codeOf(e);
      // Offline before the server answered: the session is untouched, so
      // the user may try again with the same pick.
      if (error == QrLoginErrorCode.network) {
        state = WebLoginState(
          phase: WebLoginPhase.ready,
          preview: state.preview,
          picked: code,
          error: error,
        );
        return;
      }
      state = WebLoginState(
        phase: WebLoginPhase.failed,
        preview: state.preview,
        picked: code,
        error: error,
      );
    }
  }

  /// "Không phải tôi": rejects the session.
  Future<void> notMe() async {
    if (state.phase == WebLoginPhase.submitting ||
        state.phase == WebLoginPhase.done ||
        state.phase == WebLoginPhase.rejected) {
      return;
    }
    final previous = state;
    state = state.copyWith(phase: WebLoginPhase.submitting);
    try {
      await ref.read(qrLoginRepositoryProvider).reject(payload);
      if (!ref.mounted) return;
      state = WebLoginState(
        phase: WebLoginPhase.rejected,
        preview: previous.preview,
      );
    } catch (e) {
      if (!ref.mounted) return;
      final error = _codeOf(e);
      // Already expired or rejected: nothing left to refuse.
      if (error == QrLoginErrorCode.expired) {
        state = WebLoginState(
          phase: WebLoginPhase.rejected,
          preview: previous.preview,
        );
        return;
      }
      state = WebLoginState(
        phase: WebLoginPhase.failed,
        preview: previous.preview,
        error: error,
      );
    }
  }

  static QrLoginErrorCode _codeOf(Object e) =>
      e is QrLoginError ? e.code : QrLoginErrorCode.unknown;
}
