import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const script = 'tool/check_web_bundle_size.sh';
  const baselineName = 'tool/web_bundle_baseline';

  group('web bundle size check', () {
    late Directory dir;
    late File baselineFile;
    late File summaryFile;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('kin-bundle-');
      // A copy of the script beside its own baseline, so no test edits the
      // committed one.
      Directory('${dir.path}/tool').createSync();
      File(script).copySync('${dir.path}/$script');
      baselineFile = File('${dir.path}/$baselineName')
        ..writeAsStringSync('1000000\n');
      summaryFile = File('${dir.path}/summary.md');
    });

    tearDown(() {
      dir.deleteSync(recursive: true);
    });

    File bundle(int bytes, [String path = 'main.dart.js']) {
      final file = File('${dir.path}/$path')..createSync(recursive: true);
      file.openSync(mode: FileMode.write)
        ..truncateSync(bytes)
        ..closeSync();
      return file;
    }

    // An empty GITHUB_STEP_SUMMARY counts as unset; CI sets a real one.
    ProcessResult check(List<String> args, {String summary = ''}) {
      return Process.runSync(
        'bash',
        ['${dir.path}/$script', ...args],
        environment: {'GITHUB_STEP_SUMMARY': summary},
      );
    }

    test('exactly 10% over the baseline is quiet', () {
      final result = check([bundle(1100000).path], summary: summaryFile.path);

      expect(result.exitCode, 0);
      expect(result.stdout, contains('1100000 bytes'));
      expect(result.stdout, contains('baseline 1000000 bytes'));
      expect(result.stdout, contains('+10.00%'));
      expect(result.stdout, isNot(contains('::warning::')));
      expect(summaryFile.existsSync(), isFalse);
    });

    test('one byte over 10% warns, names the baseline file and exits 0', () {
      final result = check([bundle(1100001).path]);

      expect(result.exitCode, 0);
      expect(result.stdout, contains('::warning::'));
      final warning = (result.stdout as String)
          .split('\n')
          .singleWhere((line) => line.startsWith('::warning::'));
      expect(warning, contains(baselineName));
      expect(warning, contains('1100001'));
    });

    test('the warning is appended to the step summary', () {
      summaryFile.writeAsStringSync('earlier step\n');

      final result = check([bundle(1200000).path], summary: summaryFile.path);

      expect(result.exitCode, 0);
      final warning = (result.stdout as String)
          .split('\n')
          .singleWhere((line) => line.startsWith('::warning::'));
      // The prefix is a log command; the summary is plain Markdown.
      expect(
        summaryFile.readAsStringSync(),
        'earlier step\n${warning.replaceFirst('::warning::', '')}\n',
      );
    });

    test('a smaller bundle is quiet', () {
      final result = check([bundle(900000).path]);

      expect(result.exitCode, 0);
      expect(result.stdout, contains('-10.00%'));
      expect(result.stdout, isNot(contains('::warning::')));
    });

    test('the default file is the web build beside the script', () {
      bundle(1000000, 'build/web/main.dart.js');

      final result = check([]);

      expect(result.exitCode, 0);
      expect(result.stdout, contains('1000000 bytes'));
      expect(result.stdout, contains('+0.00%'));
    });

    test('a missing bundle exits 1', () {
      final result = check(['${dir.path}/nope.js']);

      expect(result.exitCode, 1);
      expect(result.stderr, contains('nope.js'));
    });

    test('a missing baseline exits 1', () {
      baselineFile.deleteSync();

      final result = check([bundle(1).path]);

      expect(result.exitCode, 1);
      expect(result.stderr, contains(baselineName));
    });

    for (final bad in ['', '\n', '0\n', 'abc\n', '3.5\n', '-5\n', '1\n2\n']) {
      test('a baseline of ${bad.replaceAll('\n', r'\n')} exits 1', () {
        baselineFile.writeAsStringSync(bad);

        final result = check([bundle(1).path]);

        expect(result.exitCode, 1);
        expect(result.stderr, contains(baselineName));
      });
    }

    for (final ok in ['1000000', '1000000\r\n']) {
      test('a baseline written as ${ok.replaceAll('\r\n', r'\r\n')} works', () {
        baselineFile.writeAsStringSync(ok);

        final result = check([bundle(1000000).path]);

        expect(result.exitCode, 0);
        expect(result.stdout, contains('baseline 1000000 bytes'));
      });
    }

    test('the committed script runs against the committed baseline', () {
      final baseline = File(baselineName).readAsStringSync().trim();

      final result = Process.runSync(
        script,
        [bundle(int.parse(baseline)).path],
        environment: {'GITHUB_STEP_SUMMARY': ''},
      );

      expect(result.exitCode, 0);
      expect(result.stdout, contains('baseline $baseline bytes'));
    });
  });
}
