import 'package:easy_localization/easy_localization.dart';
import 'package:material_ui/material_ui.dart';

/// The locales the app ships translations for (D-035).
const supportedLocales = [Locale('en'), Locale('ar')];

/// Folder of the translation JSON files (declared under `assets/` in pubspec).
const translationsPath = 'assets/translations';

/// Localization delegates for every `MaterialApp` (the app and the test
/// harnesses): easy_localization's own strings, plus the Material, Cupertino
/// and Widgets strings of `material_ui` / `cupertino_ui` (D-047).
///
/// Never use easy_localization's `context.localizationDelegates`: it lists
/// the `flutter_localizations` delegates, which do not serve `material_ui`
/// widgets, so Arabic has no Material or Cupertino strings.
List<LocalizationsDelegate<dynamic>> appLocalizationDelegates(
  BuildContext context,
) => [
  EasyLocalization.of(context)!.delegate,
  ...GlobalMaterialLocalizations.delegates,
];
