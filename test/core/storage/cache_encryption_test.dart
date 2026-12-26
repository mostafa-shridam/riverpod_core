import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:riverpod_core/core/storage/hive_boxes.dart';
import 'package:riverpod_core/core/storage/secure_storage.dart';

import '../../helpers/helpers.dart';

const _secret = 'ana@example.com-order-4711';

/// A keystore that fails, as some Android devices do.
class _BrokenSecureStorage extends FakeSecureStorage {
  @override
  Future<String?> read(String key) => throw Exception('keystore failure');

  @override
  Future<void> write(String key, String value) =>
      throw Exception('keystore failure');
}

void main() {
  late Directory dir;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('cache_encryption_test');
    Hive.init(dir.path);
  });

  tearDown(() async {
    await Hive.close();
    await dir.delete(recursive: true);
  });

  String boxBytes() => latin1.decode(
    File('${dir.path}/${HiveBoxNames.cache}.hive').readAsBytesSync(),
  );

  group('cache box encryption (S-03, D-048)', () {
    test(
      'the key is generated once, kept in secure storage and reused',
      () async {
        final secure = FakeSecureStorage();

        final first = await openCacheBox(secure);
        await first.close();
        final stored = secure.values[SecureKeys.cacheEncryptionKey];
        expect(stored, isNotNull);
        expect(base64Decode(stored!), hasLength(32));

        final second = await openCacheBox(secure);
        expect(secure.values[SecureKeys.cacheEncryptionKey], stored);
        await second.close();
      },
    );

    test('cached values are not readable in the file on disk', () async {
      final box = await openCacheBox(FakeSecureStorage());
      await box.put('user/1/orders', {'payload': _secret});
      await box.close();

      expect(boxBytes(), isNot(contains(_secret)));
    });

    test('values survive a restart with the same key', () async {
      final secure = FakeSecureStorage();
      final box = await openCacheBox(secure);
      await box.put('k', {'payload': _secret});
      await box.close();

      final reopened = await openCacheBox(secure);
      expect(reopened.get('k'), {'payload': _secret});
    });

    test(
      'a lost key (logout, restore) starts an empty box, never garbage',
      () async {
        final secure = FakeSecureStorage();
        final box = await openCacheBox(secure);
        await box.put('k', {'payload': _secret});
        await box.close();

        await secure.clearAll();
        final reopened = await openCacheBox(secure);

        expect(reopened.isEmpty, isTrue);
        await reopened.put('k2', {'payload': 'fresh'});
        expect(reopened.get('k2'), {'payload': 'fresh'});
      },
    );

    test('an old unencrypted cache box is replaced', () async {
      final plain = await Hive.openBox<Map<dynamic, dynamic>>(
        HiveBoxNames.cache,
      );
      await plain.put('k', {'payload': _secret});
      await plain.close();

      final box = await openCacheBox(
        FakeSecureStorage({
          SecureKeys.cacheEncryptionKey: base64Encode(Hive.generateSecureKey()),
        }),
      );

      expect(box.get('k'), isNull);
      await box.close();
      expect(boxBytes(), isNot(contains(_secret)));
    });

    test('an invalid stored key is replaced by a new one', () async {
      final secure = FakeSecureStorage({
        SecureKeys.cacheEncryptionKey: 'not-a-key',
      });

      final box = await openCacheBox(secure);
      await box.close();

      final stored = secure.values[SecureKeys.cacheEncryptionKey]!;
      expect(stored, isNot('not-a-key'));
      expect(base64Decode(stored), hasLength(32));
    });

    test('a failing keystore still opens an encrypted, empty box', () async {
      final box = await openCacheBox(_BrokenSecureStorage());
      await box.put('k', {'payload': _secret});
      await box.close();

      expect(boxBytes(), isNot(contains(_secret)));
    });
  });
}
