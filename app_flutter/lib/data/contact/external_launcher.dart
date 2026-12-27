import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

const Set<String> _allowedExternalSchemes = {
  'https',
  'tel',
  'mailto',
  'geo',
  'momo',
  'zalopay',
  'vnpay',
};

/// Returns true only when [uri] uses a permitted external scheme.
bool isAllowedExternalUri(Uri uri, {bool allowHttp = kDebugMode}) {
  final scheme = uri.scheme.toLowerCase();
  if (_allowedExternalSchemes.contains(scheme)) return true;
  if (allowHttp && scheme == 'http') return true;
  return false;
}

/// Port over "open this URL in another app", so tests never touch the OS.
abstract class ExternalLauncher {
  Future<bool> canOpen(Uri uri);
  Future<bool> open(Uri uri);
}

class UrlLauncherExternalLauncher implements ExternalLauncher {
  const UrlLauncherExternalLauncher({this.allowHttp = kDebugMode});

  /// Plain `http` pages too: only for a link the user chose to open while
  /// seeing its domain.
  final bool allowHttp;

  @override
  Future<bool> canOpen(Uri uri) async {
    if (!isAllowedExternalUri(uri, allowHttp: allowHttp)) return false;
    return canLaunchUrl(uri);
  }

  @override
  Future<bool> open(Uri uri) async {
    if (!isAllowedExternalUri(uri, allowHttp: allowHttp)) return false;
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class FakeExternalLauncher implements ExternalLauncher {
  FakeExternalLauncher({
    this.unsupportedSchemes = const {},
    this.failOpen = false,
  });

  /// Schemes this "device" cannot handle (e.g. `tel` on a tablet).
  final Set<String> unsupportedSchemes;
  final bool failOpen;

  /// URLs that were opened, in order.
  final opened = <Uri>[];

  /// How many times the platform was asked (a probe is a platform call).
  int canOpenCalls = 0;

  @override
  Future<bool> canOpen(Uri uri) async {
    canOpenCalls++;
    return !unsupportedSchemes.contains(uri.scheme);
  }

  @override
  Future<bool> open(Uri uri) async {
    if (failOpen || unsupportedSchemes.contains(uri.scheme)) return false;
    opened.add(uri);
    return true;
  }
}
