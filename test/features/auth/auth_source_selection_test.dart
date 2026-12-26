import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod_core/core/auth/auth_endpoints.dart';
import 'package:riverpod_core/core/config/app_config.dart';
import 'package:riverpod_core/core/config/flavor.dart';
import 'package:riverpod_core/core/config/log_level.dart';
import 'package:riverpod_core/core/storage/secure_storage.dart';
import 'package:riverpod_core/features/auth/data/sources/auth_mock_source.dart';
import 'package:riverpod_core/features/auth/data/sources/auth_remote_source.dart';

import '../../helpers/helpers.dart';

AppConfig _config(Flavor flavor) => AppConfig(
  flavor: flavor,
  appName: 'Test',
  apiBaseUrl: 'https://api.example.test',
  connectTimeout: const Duration(seconds: 15),
  receiveTimeout: const Duration(seconds: 15),
  logLevel: LogLevel.off,
  enableCrashReporting: false,
  enableAnalytics: false,
);

AuthRemoteSource _sourceFor(Flavor flavor) {
  final container = createContainer(
    overrides: [
      appConfigProvider.overrideWithValue(_config(flavor)),
      secureStorageProvider.overrideWithValue(FakeSecureStorage()),
    ],
  );
  return container.read(authRemoteSourceProvider);
}

void main() {
  group('auth source selection (D-046)', () {
    test('dev uses the mock while authUseMockSource is on', () {
      expect(
        _sourceFor(Flavor.dev),
        authUseMockSource ? isA<MockAuthSource>() : isA<HttpAuthRemoteSource>(),
      );
    });

    test('staging never uses the mock', () {
      expect(_sourceFor(Flavor.staging), isA<HttpAuthRemoteSource>());
    });

    test('prod never uses the mock', () {
      expect(_sourceFor(Flavor.prod), isA<HttpAuthRemoteSource>());
    });
  });
}
