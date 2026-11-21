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

    test('the analyze & test job builds the web release after tests', () {
      final job = lines.indexWhere(
        (line) => line.trim() == 'name: KIN analyze & test (Flutter)',
      );
      final tests = indexOfRun('flutter test');
      final webBuild = indexOfRun('flutter build web --release');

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
        final smokeJob = text.substring(smoke);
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
      final text = lines.join('\n');
      final analyze = text.indexOf('name: KIN analyze & test (Flutter)');
      final preview = text.indexOf('\n  preview:');
      final analyzeJob = text.substring(analyze, preview);
      expect(analyzeJob, isNot(contains('firebase deploy')));
      expect(analyzeJob, isNot(contains('upload-artifact')));
    });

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
        final webBuild = indexOfRun('flutter build web --release');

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
