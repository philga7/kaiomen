import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The argument list of [IconButton]( starting at [open], or null when the
/// parens do not close.
String? _iconButtonArgs(String source, int open) {
  var depth = 0;
  var quote = '';
  var escaped = false;
  for (var i = open; i < source.length; i++) {
    final char = source[i];
    if (quote.isNotEmpty) {
      if (escaped) {
        escaped = false;
        continue;
      }
      if (char == r'\') {
        escaped = true;
        continue;
      }
      if (char == quote) quote = '';
      continue;
    }
    if (char == "'" || char == '"') {
      quote = char;
      continue;
    }
    if (char == '(') depth++;
    if (char == ')') {
      depth--;
      if (depth == 0) return source.substring(open, i);
    }
  }
  return null;
}

void main() {
  test('every IconButton in lib/ has a tooltip or a semantics label', () {
    final missing = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      var start = 0;
      while (true) {
        final at = source.indexOf('IconButton(', start);
        if (at < 0) break;
        final args = _iconButtonArgs(source, at + 'IconButton'.length);
        final line = source.substring(0, at).split('\n').length;
        if (args == null ||
            (!args.contains('tooltip:') && !args.contains('semanticsLabel:'))) {
          missing.add('${entity.path}:$line');
        }
        start = at + 'IconButton('.length;
      }
    }
    expect(missing, isEmpty, reason: missing.join('\n'));
  });
}
