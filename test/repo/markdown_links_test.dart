import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Returns the relative link targets in [content] (found in [file]) that do
/// not resolve to an existing file or directory.
List<String> brokenLinks(String file, String content) {
  final withoutCode = content.replaceAll(
    RegExp(r'^(```|~~~).*?^\1.*$', multiLine: true, dotAll: true),
    '',
  );
  final link = RegExp(r'\[[^\]]*\]\(\s*<?([^)\s>]+)>?(?:\s+"[^"]*")?\s*\)');
  final scheme = RegExp(r'^[a-zA-Z][a-zA-Z0-9+.-]*:');
  final slash = file.lastIndexOf('/');
  final dir = slash == -1 ? '' : file.substring(0, slash);
  final broken = <String>[];
  for (final m in link.allMatches(withoutCode)) {
    var target = m.group(1)!;
    if (target.startsWith('#') || scheme.hasMatch(target)) continue;
    target = target.split('#').first.split('?').first;
    if (target.isEmpty) continue;
    final decoded = Uri.decodeFull(target);
    final base = decoded.startsWith('/') ? '' : dir;
    final resolved = Uri.parse(
      '${base.isEmpty ? '' : '$base/'}${decoded.replaceFirst(RegExp(r'^/'), '')}',
    ).normalizePath().path;
    if (!FileSystemEntity.isFileSync(resolved) &&
        !FileSystemEntity.isDirectorySync(resolved)) {
      broken.add(target);
    }
  }
  return broken;
}

void main() {
  group('markdown links', () {
    test('a broken relative link in a fixture is reported', () {
      const fixture = 'See [gone](does/not/exist.md#intro) for details.';
      expect(brokenLinks('docs/fixture.md', fixture), ['does/not/exist.md']);
    });

    test('external, anchor-only and existing links are ignored', () {
      const fixture = '''
[web](https://example.com/x) [mail](mailto:a@b.c) [top](#top)
[real](../README.md#usage) [titled](../README.md "Title")
```
[in code](nope.md)
```
''';
      expect(brokenLinks('docs/fixture.md', fixture), isEmpty);
    });

    test('tracked .md and .mdc files have no broken relative links', () {
      final result = Process.runSync('git', ['ls-files', '*.md', '*.mdc']);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final files = (result.stdout as String)
          .split('\n')
          .where((f) => f.isNotEmpty)
          .where((f) => f != 'CHANGELOG.md')
          .where((f) => !f.startsWith('build/'))
          .where((f) => !f.startsWith('.dart_tool/'))
          .where((f) => File(f).existsSync());
      final broken = <String>[];
      for (final f in files) {
        for (final link in brokenLinks(f, File(f).readAsStringSync())) {
          broken.add('$f -> $link');
        }
      }
      expect(broken, isEmpty, reason: broken.join('\n'));
    });
  });
}
