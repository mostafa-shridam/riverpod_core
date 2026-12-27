import 'package:hive_ce/hive_ce.dart';
import 'package:riverpod_core/core/storage/prefs_storage.dart';
import 'package:riverpod_core/core/storage/secure_storage.dart';

/// Marker stored once the secrets were rewritten with
/// [secureStorageIOSOptions].
const _currentAccessibility = 'first_unlock_this_device';

/// Rewrites every stored secret once, so items written with the old keychain
/// accessibility move to [secureStorageIOSOptions] (S-15, D-050).
///
/// Nobody is logged out: `flutter_secure_storage` still reads an item written
/// with another accessibility, and a write replaces it with the new one. A
/// keystore failure never blocks startup; the migration runs again on the
/// next start. Runs in bootstrap before anything reads a secret.
Future<void> migrateSecureStorage(
  SecureStorage secure,
  Box<dynamic> settings,
) async {
  if (settings.get(PrefKeys.secureStorageMigration) == _currentAccessibility) {
    return;
  }
  try {
    for (final key in SecureKeys.all) {
      final value = await secure.read(key);
      if (value != null) await secure.write(key, value);
    }
  } on Object {
    return;
  }
  await settings.put(PrefKeys.secureStorageMigration, _currentAccessibility);
}
