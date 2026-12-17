import 'app_config.dart';

class SyncConfig {
  const SyncConfig({
    this.baseBackoff = AppConfig.syncBaseBackoff,
    this.maxBackoff = AppConfig.syncMaxBackoff,
    this.failureThreshold = AppConfig.syncFailureThreshold,
    this.maxAttempts = AppConfig.syncMaxAttempts,
  });

  final Duration baseBackoff;
  final Duration maxBackoff;
  final int failureThreshold;
  final int maxAttempts;

  Duration backoffForAttempt(int attempt) {
    if (attempt <= 0) return Duration.zero;
    final exponent = attempt > 21 ? 20 : attempt - 1;
    final millis = baseBackoff.inMilliseconds * (1 << exponent);
    final capped = millis > maxBackoff.inMilliseconds
        ? maxBackoff.inMilliseconds
        : millis;
    return Duration(milliseconds: capped);
  }
}
