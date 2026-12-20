import 'package:photobooking/data/config/app_config.dart';

/// Where the app gets its [AppConfig] (booking-be `GET /v1/config`, be#65).
abstract class ConfigRepository {
  /// The cached copy when there is one that still parses, else a fresh fetch.
  /// Throws [ConfigLoadException] when there is no cache and the fetch fails.
  Future<AppConfig> load();

  /// Fetches again (conditionally, with the cached ETag) and stores the result
  /// for the next [load]. Returns the new config, or null when the server
  /// answered `304` or the fetch failed (the cache is kept).
  Future<AppConfig?> refresh();
}

/// The config could not be loaded and there is no usable cached copy.
/// [status] is the HTTP status, 0 when the server was not reached; [code] is
/// the server's error code, `network`, or `invalid_body`.
class ConfigLoadException implements Exception {
  const ConfigLoadException(this.status, this.code);

  final int status;
  final String code;

  static const network = 'network';
  static const invalidBody = 'invalid_body';

  @override
  String toString() => 'ConfigLoadException($status, $code)';
}

/// Loads the config for this session: [ConfigRepository.load], then
/// [AppConfig.use]. One background [ConfigRepository.refresh] stores a newer
/// copy for the next launch only; the running session keeps the values its
/// screens were built with (no mid-session swap).
Future<AppConfig> bootstrapConfig(ConfigRepository repo) async {
  final config = await repo.load();
  AppConfig.use(config);
  // Errors are already folded into null by refresh(); this only guards
  // against a repository that throws anyway.
  repo.refresh().ignore();
  return config;
}
