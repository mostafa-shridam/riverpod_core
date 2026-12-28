import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// D-051: generated code always lives in a `generated/` folder next to its
/// source: `lib/<dir>/foo.dart` -> `lib/<dir>/generated/foo.g.dart` and
/// `lib/<dir>/generated/foo.freezed.dart`. `lib/generated/` (localization)
/// follows the same rule.

/// True for a file name that a code generator writes.
bool isGeneratedFile(String path) =>
    path.endsWith('.g.dart') || path.endsWith('.freezed.dart');

/// True when [path] sits directly inside a folder named `generated`.
bool isInGeneratedFolder(String path) {
  final segments = path.replaceAll(r'\', '/').split('/');
  return segments.length >= 2 && segments[segments.length - 2] == 'generated';
}

/// A `part` directive that points at a generated file.
final _generatedPart = RegExp(
  r'''^part\s+['"]([^'"]+\.(?:g|freezed)\.dart)['"]\s*;''',
  multiLine: true,
);

/// Generated `part` targets in [source] that are not `generated/<file>`.
List<String> misplacedParts(String source) => [
  for (final match in _generatedPart.allMatches(source))
    if (!RegExp(r'^generated/[^/]+$').hasMatch(match.group(1)!))
      match.group(1)!,
];

Iterable<File> _dartFiles(String root, {String suffix = '.dart'}) sync* {
  final dir = Directory(root);
  if (!dir.existsSync()) return;
  for (final entity in dir.listSync(recursive: true)) {
    if (entity is File && entity.path.endsWith(suffix)) yield entity;
  }
}

void main() {
  group('self-test of the rule', () {
    test('a generated file inside generated/ is accepted', () {
      expect(isInGeneratedFolder('lib/core/auth/generated/x.g.dart'), isTrue);
      expect(isInGeneratedFolder('lib/generated/locale_keys.g.dart'), isTrue);
    });

    test('a generated file beside its source is rejected', () {
      expect(isInGeneratedFolder('lib/core/auth/x.g.dart'), isFalse);
      expect(isInGeneratedFolder('lib/core/generated/auth/x.g.dart'), isFalse);
    });

    test('recognises generated file names only', () {
      expect(isGeneratedFile('a/b.g.dart'), isTrue);
      expect(isGeneratedFile('a/b.freezed.dart'), isTrue);
      expect(isGeneratedFile('a/b.dart'), isFalse);
      expect(isGeneratedFile('a/big.dart'), isFalse);
    });

    test('flags a part directive that is not generated/<file>', () {
      expect(
        misplacedParts(
          "part 'x.g.dart';\n"
          "part 'generated/x.freezed.dart';\n"
          "part 'other/generated/x.g.dart';\n",
        ),
        ['x.g.dart', 'other/generated/x.g.dart'],
      );
    });
  });

  test('every generated file sits in a generated/ folder', () {
    final misplaced = [
      for (final root in ['lib', 'test', 'integration_test'])
        for (final file in _dartFiles(root))
          if (isGeneratedFile(file.path) && !isInGeneratedFolder(file.path))
            file.path,
    ];
    expect(
      misplaced,
      isEmpty,
      reason:
          'Generated files belong in a generated/ folder next to their '
          'source (D-051). Check build.yaml and the part directive, then run '
          'dart run build_runner build --delete-conflicting-outputs.',
    );
  });

  test('every generated part directive under lib/ points into generated/', () {
    final failures = <String>[
      for (final file in _dartFiles('lib'))
        if (!isGeneratedFile(file.path))
          for (final part in misplacedParts(file.readAsStringSync()))
            '${file.path}: $part',
    ];
    expect(failures, isEmpty, reason: "Use part 'generated/<file>' (D-051).");
  });

  test('the feature templates write their parts into generated/', () {
    final templates = _dartFiles('.fttemplates', suffix: '.dart.tmpl').toList();
    expect(templates, isNotEmpty);
    final failures = <String>[
      for (final file in templates)
        for (final part in misplacedParts(file.readAsStringSync()))
          '${file.path}: $part',
    ];
    expect(failures, isEmpty, reason: "Use part 'generated/<file>' (D-051).");
  });
}
