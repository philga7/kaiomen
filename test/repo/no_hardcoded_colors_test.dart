import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// KIN-46 / KIN-47: colors come only from `lib/core/theme`.
final _literal = RegExp(r'\bColor\s*\(\s*0x|\bColor\.from(ARGB|RGBO)\s*\(');

void main() {
  test('no hardcoded Color literals outside lib/core/theme', () {
    final violations = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      final path = file.path.replaceAll(r'\', '/');
      if (path.startsWith('lib/core/theme/')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (_literal.hasMatch(lines[i])) {
          violations.add('$path:${i + 1}: ${lines[i].trim()}');
        }
      }
    }
    expect(violations, isEmpty);
  });
}
