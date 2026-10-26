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

    test('the web build is not allowed to fail quietly', () {
      expect(lines.join('\n'), isNot(contains('continue-on-error')));
    });

    test('CI does not deploy', () {
      final text = lines.join('\n');
      expect(text, isNot(contains('firebase deploy')));
      expect(text, isNot(contains('upload-artifact')));
    });

    test('checks brand icons with npm ci && npm run check before web build', () {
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
      expect(text, contains("cache-dependency-path: tool/brand_icons/package-lock.json"));
      expect(text, contains("cache: npm"));
    });
  });
}
