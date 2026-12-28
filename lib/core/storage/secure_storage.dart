import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'generated/secure_storage.g.dart';

/// Keys of secrets. Never log values read from here.
abstract final class SecureKeys {
  static const accessToken = 'auth.accessToken';
  static const refreshToken = 'auth.refreshToken';

  /// The signed-in user (JSON), written by `SessionController`.
  static const user = 'auth.user';

  /// AES key of the Hive cache box (S-03, D-048). Deleted on logout like
  /// every secret, so the next start uses a new key and an empty cache.
  static const cacheEncryptionKey = 'storage.cacheEncryptionKey';

  /// Every key the app stores. A new key must be added here, so the keychain
  /// migration (`migrateSecureStorage`) covers it.
  static const all = {accessToken, refreshToken, user, cacheEncryptionKey};
}

/// iOS keychain options (S-15, D-050): readable after the first unlock (also
/// in the background, e.g. a push handler), never synced to iCloud Keychain,
/// never restored to another device from a backup.
const secureStorageIOSOptions = IOSOptions(
  accessibility: KeychainAccessibility.first_unlock_this_device,
  synchronizable: false,
);

/// Secret store on the platform keystore (`flutter_secure_storage`).
class SecureStorage {
  SecureStorage(this._storage);

  /// The platform keystore store. Used by [secureStorageProvider] and by
  /// bootstrap, which needs it before the provider container exists.
  SecureStorage.platform()
    : this(const FlutterSecureStorage(iOptions: secureStorageIOSOptions));

  final FlutterSecureStorage _storage;

  Future<String?> read(String key) => _storage.read(key: key);

  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  Future<void> delete(String key) => _storage.delete(key: key);

  /// Removes every secret the app stored. Used on logout.
  Future<void> clearAll() => _storage.deleteAll();

  Future<String?> readAccessToken() => read(SecureKeys.accessToken);

  Future<String?> readRefreshToken() => read(SecureKeys.refreshToken);
}

/// Secret store for the whole app.
@Riverpod(keepAlive: true)
SecureStorage secureStorage(Ref ref) {
  return SecureStorage.platform();
}
