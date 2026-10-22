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
  });
}
