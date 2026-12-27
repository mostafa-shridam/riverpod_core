import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:riverpod_core/core/storage/secure_storage.dart';
import 'package:riverpod_core/core/storage/secure_storage_migration.dart';

import '../../helpers/helpers.dart';

void main() {
  test('read, write and delete a value', () async {
    final storage = FakeSecureStorage();
    await storage.write('k', 'v');
    expect(await storage.read('k'), 'v');
    await storage.delete('k');
    expect(await storage.read('k'), isNull);
  });

  test('token helpers read the documented keys', () async {
    final storage = FakeSecureStorage({
      SecureKeys.accessToken: 'access',
      SecureKeys.refreshToken: 'refresh',
    });
    expect(await storage.readAccessToken(), 'access');
    expect(await storage.readRefreshToken(), 'refresh');
  });

  test('clearAll removes every secret', () async {
    final storage = FakeSecureStorage({
      SecureKeys.accessToken: 'access',
      SecureKeys.refreshToken: 'refresh',
    });
    await storage.clearAll();
    expect(storage.values, isEmpty);
  });

  test('the fake is what a container override provides', () async {
    final container = createContainer(
      overrides: [secureStorageProvider.overrideWithValue(FakeSecureStorage())],
    );
    final storage = container.read(secureStorageProvider);
    await storage.write(SecureKeys.accessToken, 'a');
    expect(await storage.readAccessToken(), 'a');
  });

  group('iOS keychain accessibility (S-15, D-050)', () {
    test('the platform store keeps items on this device only', () {
      expect(
        secureStorageIOSOptions.accessibility,
        KeychainAccessibility.first_unlock_this_device,
      );
      expect(secureStorageIOSOptions.synchronizable, isFalse);
    });

    test('SecureKeys.all lists every key the app stores', () {
      expect(SecureKeys.all, {
        SecureKeys.accessToken,
        SecureKeys.refreshToken,
        SecureKeys.user,
        SecureKeys.cacheEncryptionKey,
      });
    });

    test('migration rewrites every stored value once and keeps it', () async {
      final storage = _CountingSecureStorage({
        SecureKeys.accessToken: 'access',
        SecureKeys.refreshToken: 'refresh',
        SecureKeys.user: '{"id":"u1"}',
      });
      final settings = await openTestStorage();

      await migrateSecureStorage(storage, settings.settings);
      await migrateSecureStorage(storage, settings.settings);

      expect(storage.writes, [
        SecureKeys.accessToken,
        SecureKeys.refreshToken,
        SecureKeys.user,
      ]);
      expect(storage.values, {
        SecureKeys.accessToken: 'access',
        SecureKeys.refreshToken: 'refresh',
        SecureKeys.user: '{"id":"u1"}',
      });
    });

    test(
      'a failing keystore never blocks startup and retries next time',
      () async {
        final storage = _CountingSecureStorage({SecureKeys.accessToken: 'a'})
          ..failReads = true;
        final settings = await openTestStorage();

        await migrateSecureStorage(storage, settings.settings);
        storage.failReads = false;
        await migrateSecureStorage(storage, settings.settings);

        expect(storage.writes, [SecureKeys.accessToken]);
        expect(storage.values, {SecureKeys.accessToken: 'a'});
      },
    );
  });
}

/// Records writes; can fail reads like a broken keystore.
class _CountingSecureStorage extends FakeSecureStorage {
  _CountingSecureStorage(super.initial);

  final List<String> writes = [];
  bool failReads = false;

  @override
  Future<String?> read(String key) {
    if (failReads) throw Exception('keystore failure');
    return super.read(key);
  }

  @override
  Future<void> write(String key, String value) {
    writes.add(key);
    return super.write(key, value);
  }
}
