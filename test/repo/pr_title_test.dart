import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String prTitleWorkflow() =>
      File('.github/workflows/pr-title.yml').readAsStringSync();

  ProcessResult runCheckPrTitle(String title) {
    final env = Map<String, String>.from(Platform.environment)
      ..['PR_TITLE'] = title;
    return Process.runSync(
      'node',
      ['scripts/check-pr-title.mjs'],
      environment: env,
    );
  }

  group('pr-title.yml', () {
    test('workflow and job are named PR title', () {
      final text = prTitleWorkflow();

      expect(text, contains('name: PR title'));
      expect(
        RegExp(r'^\s*name:\s*PR title$', multiLine: true).allMatches(text).length,
        greaterThanOrEqualTo(2),
      );
    });

    test('triggers on pull_request when the title can change', () {
      final lines = prTitleWorkflow().split('\n');

      // A push (synchronize) never changes the title, so it is left out.
      expect(lines, contains('    types: [opened, edited, reopened]'));
    });

    test('run line invokes node script without interpolating title', () {
      final lines = prTitleWorkflow().split('\n');
      final runLine = lines.firstWhere(
        (line) => line.trim().startsWith('run: node scripts/check-pr-title.mjs'),
        orElse: () => '',
      );

      expect(runLine, '        run: node scripts/check-pr-title.mjs');
      expect(runLine, isNot(contains(r'${{')));
    });

    test('passes title via PR_TITLE env', () {
      final text = prTitleWorkflow();

      expect(
        text,
        contains(r'PR_TITLE: ${{ github.event.pull_request.title }}'),
      );
    });

    test('uses Node 22, checkout v7, and contents read', () {
      final text = prTitleWorkflow();

      expect(text, contains("node-version: '22'"));
      expect(text, contains('actions/checkout@v7'));
      expect(text, contains('contents: read'));
    });
  });

  group('claude-review.yml', () {
    test('pull_request types line does not contain edited', () {
      final lines = File('.github/workflows/claude-review.yml')
          .readAsStringSync()
          .split('\n');
      final typesLine = lines.firstWhere(
        (line) => line.trim().startsWith('types:'),
        orElse: () => '',
      );

      expect(typesLine, isNot(contains('edited')));
    });
  });

  group('check-pr-title.mjs', () {
    test('accepts valid PR titles', () {
      for (final title in [
        'ci(KIN-124): Claude workflow parity with informed-news and a PR-title check',
        'feat(KIN-1): add a chapter',
        'fix(KIN-1, KIN-2): two keys',
        'docs: notes only',
        'feat(KIN-1)!: breaking',
      ]) {
        final result = runCheckPrTitle(title);
        expect(result.exitCode, 0, reason: 'title: $title\n${result.stderr}');
      }
    });

    test('rejects invalid PR titles', () {
      for (final title in [
        'not a title',
        'feat: missing key',
        'feat(KIN-1): mentions KIN-9 in the subject',
        'feat(KIN-1, extra): mixed scope',
        '',
      ]) {
        final result = runCheckPrTitle(title);
        expect(result.exitCode, isNot(0), reason: 'title: $title');
      }
    });
  });
}
