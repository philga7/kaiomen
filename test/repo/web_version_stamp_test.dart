import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const sha = '0123456789abcdef0123456789abcdef01234567';

  group('deployed version.json', () {
    late Directory dir;
    late File versionFile;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('kin-version-');
      versionFile = File('${dir.path}/version.json');
      final stamped = const JsonEncoder.withIndent('  ').convert({
        'app_name': 'kindling',
        'version': '1.0.0',
        'build_number': '1',
        'package_name': 'kindling',
      });
      versionFile.writeAsStringSync('$stamped\n');
    });

    tearDown(() {
      dir.deleteSync(recursive: true);
    });

    test('an unexpected version.json field names the allow-list', () {
      final extra = jsonDecode(versionFile.readAsStringSync()) as Map;
      extra['channel'] = 'preview';
      versionFile.writeAsStringSync('${jsonEncode(extra)}\n');

      final result = Process.runSync(
        'tool/write_web_build_sha.sh',
        [sha, '0.12.0', '0'],
        environment: {'VERSION_JSON_PATH': versionFile.path},
      );

      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('tool/write_web_build_sha.sh'));
      expect(result.stderr, contains('channel'));
    });

    test('a release stamp replaces pubspec 1.0.0+1 and keeps the sha', () {
      final result = Process.runSync(
        'tool/write_web_build_sha.sh',
        [sha, '0.12.0', '0'],
        environment: {'VERSION_JSON_PATH': versionFile.path},
      );

      expect(result.exitCode, 0, reason: '${result.stderr}');
      final data =
          jsonDecode(versionFile.readAsStringSync()) as Map<String, dynamic>;
      expect(data['version'], '0.12.0');
      expect(data['build_number'], '0');
      expect(data['sha'], sha);
      expect(data['app_name'], 'kindling');
      expect(data['package_name'], 'kindling');
      expect(data.keys.toSet(), {
        'app_name',
        'version',
        'build_number',
        'package_name',
        'sha',
      });
    });
  });

  group('release version source', () {
    test('a preview uses the latest reachable tag, not pubspec 1.0.0+1', () {
      final dir = Directory.systemTemp.createTempSync('kin-tag-');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}/pubspec.yaml').writeAsStringSync('version: 1.0.0+1\n');
      _git(dir, ['init']);
      _git(dir, ['config', 'user.email', 'kindling-test@example.com']);
      _git(dir, ['config', 'user.name', 'Kindling Test']);
      _git(dir, ['add', 'pubspec.yaml']);
      _git(dir, ['commit', '-m', 'init']);
      _git(dir, ['tag', 'v0.12.0']);
      File(
        '${dir.path}/pubspec.yaml',
      ).writeAsStringSync('version: 1.0.0+1\n# still the store placeholder\n');
      _git(dir, ['add', 'pubspec.yaml']);
      _git(dir, ['commit', '-m', 'later']);

      final result = Process.runSync(
        _versionScript,
        [],
        workingDirectory: dir.path,
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect((result.stdout as String).trim(), '0.12.0');
    });

    test('a nearer tag that is not a release is ignored', () {
      final dir = Directory.systemTemp.createTempSync('kin-tag-');
      addTearDown(() => dir.deleteSync(recursive: true));
      File('${dir.path}/note.txt').writeAsStringSync('one\n');
      _git(dir, ['init']);
      _git(dir, ['config', 'user.email', 'kindling-test@example.com']);
      _git(dir, ['config', 'user.name', 'Kindling Test']);
      _git(dir, ['add', 'note.txt']);
      _git(dir, ['commit', '-m', 'init']);
      _git(dir, ['tag', 'v0.12.0']);
      File('${dir.path}/note.txt').writeAsStringSync('two\n');
      _git(dir, ['add', 'note.txt']);
      _git(dir, ['commit', '-m', 'later']);
      _git(dir, ['tag', 'smoke-ok']);

      final result = Process.runSync(
        _versionScript,
        [],
        workingDirectory: dir.path,
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect((result.stdout as String).trim(), '0.12.0');
    });

    test('an explicit release tag wins over the latest ancestor', () {
      final result = Process.runSync(_versionScript, ['v0.13.0']);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect((result.stdout as String).trim(), '0.13.0');
    });
  });

  test('preview builds pass the tag version and build number 0', () {
    final preview = File('.github/workflows/preview.yml').readAsStringSync();
    expect(preview, contains('fetch-tags: true'));
    expect(preview, contains('tool/web_release_version.sh'));
    expect(preview, contains('--build-name="\$WEB_BUILD_VERSION"'));
    expect(preview, contains('--build-number=0'));
    expect(
      preview,
      contains(
        'tool/write_web_build_sha.sh "\$GITHUB_SHA" "\$WEB_BUILD_VERSION" 0',
      ),
    );
    expect(preview, isNot(contains('pubspec.yaml')));
  });
}

final String _versionScript =
    '${Directory.current.path}/tool/web_release_version.sh';

void _git(Directory dir, List<String> args) {
  final result = Process.runSync('git', args, workingDirectory: dir.path);
  expect(result.exitCode, 0, reason: '${args.join(' ')}\n${result.stderr}');
}
