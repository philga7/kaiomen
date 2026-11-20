import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = '${Directory.current.path}/tool/new_release_tag.sh';

  group('new release tag', () {
    late Directory dir;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('kin-tags-');
    });

    tearDown(() {
      dir.deleteSync(recursive: true);
    });

    test('prints the one new 0.x tag', () {
      final before = _list(dir, 'before', ['refs/tags/v0.12.0']);
      final after = _list(dir, 'after', [
        'refs/tags/v0.12.0',
        'refs/tags/v0.13.0',
      ]);
      final result = Process.runSync(script, [before.path, after.path]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect((result.stdout as String).trim(), '0.13.0');
    });

    test('prints nothing when semantic-release did not tag', () {
      final tags = ['refs/tags/v0.12.0'];
      final before = _list(dir, 'before', tags);
      final after = _list(dir, 'after', tags);
      final result = Process.runSync(script, [before.path, after.path]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect((result.stdout as String).trim(), isEmpty);
    });

    test('stops when two tags appear in one release', () {
      final before = _list(dir, 'before', ['refs/tags/v0.12.0']);
      final after = _list(dir, 'after', [
        'refs/tags/v0.12.0',
        'refs/tags/v0.13.0',
        'refs/tags/v0.14.0',
      ]);
      final result = Process.runSync(script, [before.path, after.path]);
      expect(result.exitCode, 2);
    });
  });

  group('release.yml production deploy', () {
    late String release;
    late String preview;
    late String ci;

    setUpAll(() {
      release = File('.github/workflows/release.yml').readAsStringSync();
      preview = File('.github/workflows/preview.yml').readAsStringSync();
      ci = File('.github/workflows/ci.yml').readAsStringSync();
    });

    test('deploys production only after this run tags a version', () {
      final job = release.indexOf('name: Production deploy');
      expect(job, greaterThan(-1));
      final section = release.substring(job);
      expect(section, contains("needs.release.outputs.released == 'true'"));
      expect(section, contains("vars.PRODUCTION_DEPLOY == 'true'"));
      final deployAt = section.indexOf('vercel deploy --prebuilt');
      expect(deployAt, greaterThan(-1));
      expect(
        section.substring(0, deployAt),
        isNot(contains('kindling.informedcrew.com')),
      );
      final afterDeploy = section.substring(deployAt);
      expect(afterDeploy, contains('kindling.informedcrew.com'));
      expect(afterDeploy, contains('v13/deployments/'));
      expect(afterDeploy, contains('.alias'));
      expect(afterDeploy, contains('|| json=""'));
      expect(section, contains('actions/setup-node@v7'));
      expect(section, isNot(contains('actions/setup-node@v4')));
      expect(section, contains('refs/tags/v'));
      expect(section, contains('--build-name="\$WEB_BUILD_VERSION"'));
      expect(section, contains('--build-number=0'));
      expect(section, contains('tool/write_web_build_sha.sh'));
      expect(section, contains('vercel@65.5.0'));
      expect(
        section,
        contains(
          'vercel build --yes --environment=production --token="\$VERCEL_KINDLING_TOKEN"',
        ),
      );
      expect(section, isNot(contains('--target')));
      expect(section, contains('--environment=production'));
      expect(section, contains('vercel deploy --prebuilt'));
      expect(section, isNot(contains('--prod')));
      expect(section, isNot(contains('kindling-preview.vercel.app')));
      expect(section, isNot(contains('continue-on-error')));
      expect(section, isNot(contains('/aliases')));
      expect(release, contains('tool/new_release_tag.sh'));
      expect(release, contains(r's#\^{}##'));
      expect(release, isNot(contains('--prod')));
    });

    test('preview and ci stay preview-only', () {
      expect(preview, isNot(contains('--prod')));
      expect(preview, isNot(contains('environment=production')));
      expect(ci, isNot(contains('--prod')));
      expect(ci, isNot(contains('environment=production')));
      expect(
        File('vercel.json').readAsStringSync(),
        contains('"deploymentEnabled": false'),
      );
    });
  });
}

File _list(Directory dir, String name, List<String> tags) {
  final file = File('${dir.path}/$name');
  final sorted = [...tags]..sort();
  file.writeAsStringSync('${sorted.join('\n')}\n');
  return file;
}
