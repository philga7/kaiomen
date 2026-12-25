import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ci.yml', () {
    late List<String> lines;

    setUpAll(() {
      lines = File('.github/workflows/ci.yml').readAsLinesSync();
    });

    int indexOfRun(String command) =>
        lines.indexWhere((line) => line.trim() == 'run: $command');

    int indexOfWebBuild() => lines.indexWhere(
      (line) => line.trim().startsWith('run: flutter build web --release'),
    );

    String analyzeJob() {
      final text = lines.join('\n');
      final analyze = text.indexOf('name: KIN analyze & test (Flutter)');
      final preview = text.indexOf('\n  preview:');
      expect(analyze, greaterThan(-1));
      expect(preview, greaterThan(analyze));
      return text.substring(analyze, preview);
    }

    test('the analyze & test job builds the web release after tests', () {
      final job = lines.indexWhere(
        (line) => line.trim() == 'name: KIN analyze & test (Flutter)',
      );
      final tests = indexOfRun('flutter test');
      final webBuild = indexOfWebBuild();

      expect(job, isNot(-1));
      expect(tests, greaterThan(job));
      expect(webBuild, greaterThan(tests));
    });

    test('the analyze job is not allowed to fail quietly', () {
      final text = lines.join('\n');
      final analyze = text.indexOf('name: KIN analyze & test (Flutter)');
      final preview = text.indexOf('\n  preview:');
      expect(analyze, greaterThan(-1));
      expect(preview, greaterThan(analyze));
      expect(
        text.substring(analyze, preview),
        isNot(contains('continue-on-error')),
      );
    });

    test(
      'the Web smoke job is pinned to ubuntu-24.04 until Playwright supports 26.04',
      () {
        final text = lines.join('\n');
        final smoke = text.indexOf('name: Web smoke');
        expect(smoke, greaterThan(-1));
        final release = text.indexOf('\n  release:\n');
        expect(release, greaterThan(smoke));
        final smokeJob = text.substring(smoke, release);
        expect(smokeJob, contains('runs-on: ubuntu-24.04'));
        expect(smokeJob, contains('once Playwright supports 26.04'));
        expect(smokeJob, isNot(contains('runs-on: ubuntu-latest')));
        expect(smokeJob, contains('continue-on-error: true'));

        final analyze = text.indexOf('name: KIN analyze & test (Flutter)');
        final preview = text.indexOf('\n  preview:');
        expect(analyze, greaterThan(-1));
        expect(preview, greaterThan(analyze));
        expect(
          text.substring(analyze, preview),
          contains('runs-on: ubuntu-latest'),
        );
      },
    );

    test('the analyze job does not deploy', () {
      final job = analyzeJob();
      expect(job, isNot(contains('firebase deploy')));
      expect(job, isNot(contains('wrangler')));
      expect(job, isNot(contains('CLOUDFLARE_API_TOKEN')));
    });

    test('the analyze job builds the one web release and uploads it', () {
      final job = analyzeJob();
      // Preview deploys this artifact and Web smoke tests it, so the run
      // builds web once.
      expect(
        RegExp('flutter build web').allMatches(lines.join('\n')).length,
        1,
      );
      expect(job, contains('fetch-depth: 0'));
      expect(job, contains('fetch-tags: true'));
      expect(job, contains('tool/web_release_version.sh'));
      expect(job, contains('--build-name="\$WEB_BUILD_VERSION"'));
      expect(job, contains('--build-number=0'));
      final build = job.indexOf('flutter build web --release');
      final stamp = job.indexOf('tool/write_web_build_sha.sh');
      final upload = job.indexOf('actions/upload-artifact@v4');
      expect(stamp, greaterThan(build));
      expect(upload, greaterThan(stamp));
      expect(job.substring(upload), contains('name: web-build'));
    });

    test('a docs-only pull request skips the web build and preview', () {
      final job = analyzeJob();
      expect(job, contains('docs_only: \${{ steps.changes.outputs.docs_only }}'));
      expect(job, contains('id: changes'));
      expect(job, contains("if: github.event_name == 'pull_request'"));
      expect(job, contains('git diff --no-renames --name-only HEAD^1 HEAD'));
      expect(job, contains("grep -q '^assets/'"));
      expect(job, contains(r"'^(docs/|\.cursor/)|\.md$'"));
      // Analyze and test always run; test/repo checks the docs.
      final changes = job.indexOf('id: changes');
      final analyze = job.indexOf('run: flutter analyze --fatal-infos');
      final test = job.indexOf('run: flutter test');
      expect(analyze, greaterThan(changes));
      expect(test, greaterThan(analyze));
      final skips = RegExp(
        r"if: steps\.changes\.outputs\.docs_only != 'true'",
      ).allMatches(job.substring(test)).length;
      expect(
        skips,
        5,
        reason: 'version, build, size check, stamp, and upload skip',
      );
      expect(
        lines.join('\n'),
        contains("needs.test.outputs.docs_only != 'true'"),
      );
    });

    test(
      'the web bundle size check runs on the fresh build, before upload',
      () {
        final job = analyzeJob();
        final name = job.indexOf('- name: Check web bundle size');
        final build = job.indexOf('flutter build web --release');
        final upload = job.indexOf('actions/upload-artifact@v4');
        expect(name, greaterThan(build));
        expect(upload, greaterThan(name));

        // The whole step: no other key or shell fallback can hide a failure,
        // such as a missing script.
        final step = job.substring(name, job.indexOf('\n      - ', name));
        expect(step.trimRight().split('\n').map((line) => line.trim()), [
          '- name: Check web bundle size',
          "if: steps.changes.outputs.docs_only != 'true'",
          'run: tool/check_web_bundle_size.sh',
        ]);

        // CI runs the script directly, so git must keep it executable.
        final tracked = Process.runSync('git', [
          'ls-files',
          '-s',
          'tool/check_web_bundle_size.sh',
        ]);
        expect(tracked.stdout, startsWith('100755 '));
      },
    );

    test(
      'checks brand icons with npm ci && npm run check before web build',
      () {
        final text = lines.join('\n');
        final job = lines.indexWhere(
          (line) => line.trim() == 'name: KIN analyze & test (Flutter)',
        );
        final brandCheckName = lines.indexWhere(
          (line) => line.trim() == '- name: Check brand icons',
        );
        final brandWorkingDir = lines.indexWhere(
          (line) => line.trim() == 'working-directory: tool/brand_icons',
        );
        final brandRun = indexOfRun('npm ci && npm run check');
        final webBuild = indexOfWebBuild();

        expect(job, isNot(-1));
        expect(brandCheckName, greaterThan(job));
        expect(brandWorkingDir, greaterThan(brandCheckName));
        expect(brandRun, greaterThan(brandWorkingDir));
        expect(webBuild, greaterThan(brandRun));
        expect(
          text,
          contains("cache-dependency-path: tool/brand_icons/package-lock.json"),
        );
        expect(text, contains("cache: npm"));
      },
    );
  });
}
