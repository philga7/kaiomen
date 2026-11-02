import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('CLAUDE.md states the issue-builder rules', () {
    final text = File('CLAUDE.md').readAsStringSync();
    final start = text.indexOf('## When building from an issue');
    expect(start, greaterThan(-1));

    final next = text.indexOf('\n## ', start + 1);
    final section = text.substring(start, next == -1 ? text.length : next);

    for (final rule in [
      'AGENTS.md',
      'gh pr create',
      'never merge',
      'never approve',
      'failing test first',
      'flutter analyze --fatal-infos',
      'flutter test',
      'pass/fail summary',
      'Conventional Commit',
      'KIN key',
      'Closes #',
      'docs/WHATS_NEW.md',
      'VERCEL_AUTOMATION_BYPASS_SECRET',
      'any secret',
      'Firebase',
      'network Bible fetch',
      'issue\'s scope',
      'propose anything else in the PR body',
    ]) {
      expect(section.toLowerCase(), contains(rule.toLowerCase()), reason: rule);
    }

    expect(text, contains('## When reviewing a PR'));
  });
}
