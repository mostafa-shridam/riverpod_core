import 'dart:io';

/// easy_localization emits locales in file system order, which differs between
/// macOS and Linux. This sorts them so the generated file is the same everywhere.
void main() {
  final file = File('lib/generated/codegen_loader.g.dart');
  var source = file.readAsStringSync();

  final block = RegExp(
    r'^  static const Map<String, dynamic> _(\w+) = \{.*?^  \};\n',
    multiLine: true,
    dotAll: true,
  );
  final blocks = block.allMatches(source).toList()
    ..sort((a, b) => a[1]!.compareTo(b[1]!));
  if (blocks.isEmpty) {
    throw StateError('No locale maps found in ${file.path}');
  }

  var next = 0;
  source = source.replaceAllMapped(block, (_) => blocks[next++][0]!);

  final names = [for (final match in blocks) match[1]!];
  var entry = 0;
  source = source.replaceAllMapped(RegExp(r'"\w+": _\w+,'), (_) {
    final name = names[entry++];
    return '"$name": _$name,';
  });

  file.writeAsStringSync(source);
}
