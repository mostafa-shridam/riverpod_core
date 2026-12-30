import 'dart:convert';

import 'package:hive_ce/hive_ce.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:riverpod_core/core/storage/secure_storage.dart';

part 'generated/hive_boxes.g.dart';

/// Names of the two boxes. Opened once in bootstrap (D-034).
abstract final class HiveBoxNames {
  static const settings = 'settings';
  static const cache = 'cache';
}

/// The settings box. Overridden in bootstrap with the opened box.
@Riverpod(keepAlive: true)
Box<dynamic> settingsBox(Ref ref) => throw UnimplementedError(
  'settingsBox must be overridden in bootstrap after Hive opens it.',
);

/// The cache box. Overridden in bootstrap with the opened box.
@Riverpod(keepAlive: true)
Box<Map<dynamic, dynamic>> cacheBox(Ref ref) => throw UnimplementedError(
  'cacheBox must be overridden in bootstrap after Hive opens it.',
);

/// Opens the cache box encrypted with AES-256 (S-03, D-048). The key lives in
/// [secure] (`SecureKeys.cacheEncryptionKey`) and is created on first use.
///
/// The cache only holds data the app can fetch again (D-038), so whenever the
/// box cannot be read it starts empty: a new key (first start, after logout,
/// after a restore) deletes the old file first, and a file that fails to open
/// (corrupt, or written before encryption) is deleted and created again.
///
/// A failing keystore never blocks startup: the box still opens encrypted,
/// with a key that lives only for this run.
Future<Box<Map<dynamic, dynamic>>> openCacheBox(SecureStorage secure) async {
  final stored = _decodeKey(await _readKey(secure));
  final key = stored ?? Hive.generateSecureKey();
  if (stored == null) {
    await _writeKey(secure, key);
    await Hive.deleteBoxFromDisk(HiveBoxNames.cache);
  }
  final cipher = HiveAesCipher(key);
  try {
    return await Hive.openBox<Map<dynamic, dynamic>>(
      HiveBoxNames.cache,
      encryptionCipher: cipher,
    );
  } on Object {
    await Hive.deleteBoxFromDisk(HiveBoxNames.cache);
    return Hive.openBox<Map<dynamic, dynamic>>(
      HiveBoxNames.cache,
      encryptionCipher: cipher,
    );
  }
}

Future<String?> _readKey(SecureStorage secure) async {
  try {
    return await secure.read(SecureKeys.cacheEncryptionKey);
  } on Object {
    return null;
  }
}

Future<void> _writeKey(SecureStorage secure, List<int> key) async {
  try {
    await secure.write(SecureKeys.cacheEncryptionKey, base64Encode(key));
  } on Object {
    // Kept for this run only; the next start begins with an empty cache.
  }
}

/// A stored key, or null when missing or not a 32-byte base64 value.
List<int>? _decodeKey(String? raw) {
  if (raw == null) return null;
  try {
    final key = base64Decode(raw);
    return key.length == 32 ? key : null;
  } on FormatException {
    return null;
  }
}

/// Provider overrides for opened boxes; used by bootstrap and by tests.
List<Override> storageOverrides({
  required Box<dynamic> settings,
  required Box<Map<dynamic, dynamic>> cache,
}) => [
  settingsBoxProvider.overrideWithValue(settings),
  cacheBoxProvider.overrideWithValue(cache),
];
