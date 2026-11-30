// Lists the translation keys no Dart file uses, so a screen that is gone does not leave its texts behind.
// Run from app/: dart run tool/unused_l10n.dart  (exit code 1 when there are unused keys)
import 'dart:convert';
import 'dart:io';

void main() {
  final keys = (jsonDecode(File('lib/l10n/app_uk.arb').readAsStringSync())
          as Map<String, dynamic>)
      .keys
      .where((key) => !key.startsWith('@'))
      .toList();
  final source = StringBuffer();
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is File &&
        entity.path.endsWith('.dart') &&
        !entity.path.contains('lib/l10n/generated/')) {
      source.writeln(entity.readAsStringSync());
    }
  }
  final text = source.toString();
  final unused = [
    for (final key in keys)
      if (!RegExp('\\b$key\\b').hasMatch(text)) key,
  ];
  if (unused.isEmpty) {
    stdout.writeln('No unused translation keys.');
    return;
  }
  stdout.writeln('Unused translation keys (${unused.length}):');
  unused.forEach(stdout.writeln);
  exit(1);
}
