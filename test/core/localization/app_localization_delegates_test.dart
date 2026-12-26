import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoLocalizations;
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_core/core/localization/app_locales.dart';
import 'package:riverpod_core/generated/codegen_loader.g.dart';

/// Pumps a MaterialApp with [appLocalizationDelegates] in [locale] and returns
/// the context of its home.
Future<BuildContext> _pumpWith(WidgetTester tester, Locale locale) async {
  await tester.runAsync(EasyLocalization.ensureInitialized);
  late BuildContext home;
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: supportedLocales,
      path: translationsPath,
      fallbackLocale: const Locale('en'),
      startLocale: locale,
      assetLoader: const CodegenLoader(),
      saveLocale: false,
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: appLocalizationDelegates(context),
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          home: Builder(
            builder: (context) {
              home = context;
              return const SizedBox();
            },
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  return home;
}

void main() {
  group('appLocalizationDelegates (D-047)', () {
    for (final locale in supportedLocales) {
      testWidgets('material_ui and cupertino_ui strings exist in $locale', (
        tester,
      ) async {
        final context = await _pumpWith(tester, locale);

        expect(tester.takeException(), isNull);
        expect(MaterialLocalizations.of(context), isNotNull);
        expect(CupertinoLocalizations.of(context), isNotNull);
        expect(
          Directionality.of(context),
          locale.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        );
      });
    }

    testWidgets('Arabic material strings are Arabic', (tester) async {
      final context = await _pumpWith(tester, const Locale('ar'));

      expect(MaterialLocalizations.of(context).okButtonLabel, isNot('OK'));
    });
  });

  test('no MaterialApp uses context.localizationDelegates (D-047)', () {
    // `context.localizationDelegates` (easy_localization) lists the
    // flutter_localizations delegates, which do not serve material_ui widgets.
    final hits = <String>[];
    for (final root in ['lib', 'test', 'integration_test']) {
      for (final file in Directory(root).listSync(recursive: true)) {
        if (file is! File || !file.path.endsWith('.dart')) continue;
        if (file.path.endsWith('app_localization_delegates_test.dart')) {
          continue;
        }
        final lines = file.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final line = lines[i].trimLeft();
          if (line.startsWith('//')) continue;
          if (line.contains('context.localizationDelegates')) {
            hits.add('${file.path}:${i + 1}');
          }
        }
      }
    }
    expect(hits, isEmpty, reason: 'use appLocalizationDelegates(context)');
  });
}
