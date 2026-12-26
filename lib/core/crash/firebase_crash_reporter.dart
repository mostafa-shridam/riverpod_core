import 'package:riverpod_core/core/crash/crash_backend.dart';
import 'package:riverpod_core/core/crash/crash_reporter.dart';
import 'package:riverpod_core/core/logger/app_logger.dart';

/// [CrashReporter] on Firebase Crashlytics. Selected only when Firebase is
/// configured (D-042).
///
/// Nothing leaves the device unredacted (S-04, D-048): error text, reason,
/// breadcrumbs and string custom-key values go through [AppLogger.redact].
/// The stack trace is sent as is (it holds code locations, not data).
class FirebaseCrashReporter implements CrashReporter {
  const FirebaseCrashReporter(this._backend);

  final CrashBackend _backend;

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    bool fatal = false,
    String? reason,
  }) => _backend.recordError(
    RedactedError(error),
    stackTrace,
    fatal: fatal,
    reason: reason == null ? null : AppLogger.redact(reason),
  );

  /// Only the opaque user id is sent. A null id sets an empty identifier,
  /// which is how Crashlytics clears it.
  @override
  Future<void> setUserId(String? userId) =>
      _backend.setUserIdentifier(userId ?? '');

  @override
  Future<void> setCustomKey(String key, Object value) => _backend.setCustomKey(
    key,
    value is String ? AppLogger.redact(value) : value,
  );

  @override
  Future<void> log(String message) => _backend.log(AppLogger.redact(message));

  @override
  Future<void> setCollectionEnabled({required bool enabled}) =>
      _backend.setCollectionEnabled(enabled: enabled);
}

/// The error the crash backend receives: the original error's text with
/// secrets and personal data masked.
class RedactedError {
  RedactedError(Object error) : _text = AppLogger.redact('$error');

  final String _text;

  @override
  String toString() => _text;
}
