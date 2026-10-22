import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('agent docs', () {
    test('the legacy root .cursorrules file is gone', () {
      expect(File('.cursorrules').existsSync(), isFalse);
    });

    test('AGENTS.md carries the facts folded in from .cursorrules', () {
      final agents = File('AGENTS.md').readAsStringSync();
      expect(agents, contains('story_NNN_*.json'));
      expect(agents, contains('Confluence space: **KIN**'));
    });

    test('agent docs point at AGENTS.md, not .cursorrules', () {
      const paths = [
        'AGENTS.md',
        'CLAUDE.md',
        'docs/AGENT_SKILLS.md',
        '.cursor/skills/frontend-design/SKILL.md',
        'skills-overrides/frontend-design.patch',
        'README.md',
      ];
      for (final path in paths) {
        expect(
          File(path).readAsStringSync(),
          isNot(contains('.cursorrules')),
          reason: path,
        );
      }
    });

    test('technical_spec mentions .cursorrules at most once', () {
      final spec = File('docs/technical_spec.md').readAsStringSync();
      expect('.cursorrules'.allMatches(spec).length, lessThanOrEqualTo(1));
    });
  });
}
