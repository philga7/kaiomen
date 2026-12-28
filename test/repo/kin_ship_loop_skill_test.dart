import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('kin-ship-loop skill', () {
    late String text;

    setUpAll(() {
      text = File('.cursor/skills/kin-ship-loop/SKILL.md').readAsStringSync();
    });

    String loopBlock() {
      final start = text.indexOf('```\ngate ticket ready');
      expect(start, isNot(-1));
      return text.substring(start, text.indexOf('```', start + 4));
    }

    test('names the Atlassian MCP v2 project server and tools', () {
      expect(text, contains('`Atlassian-MCP-Server`'));
      expect(text, contains('https://mcp.atlassian.com/v2/mcp'));
      expect(text, contains('`listJiraIssueTransitions`'));
      expect(text, contains('`transitionId`'));
      expect(text, contains('`addOrEditJiraIssueComment`'));
      expect(text, contains('`createJiraIssueLink`'));
      expect(text, contains('`listJiraIssueComments`'));
      expect(text, isNot(contains('`user-Atlassian-MCP-Server`')));
      expect(text, isNot(contains('`project-0-kindling-Atlassian-MCP-Server`')));
      expect(text, isNot(contains('`getTransitionsForJiraIssue`')));
      expect(text, isNot(contains('`addCommentToJiraIssue`')));
    });

    test('covers multi-ticket PRs', () {
      expect(text, contains('### Multi-ticket PRs'));
      expect(text, contains('names every KIN key'));
      expect(text, contains('one commit per ticket'));
      expect(text, contains('gh pr merge <n> --squash --delete-branch'));
      expect(text, isNot(contains('gh pr merge <n> --rebase --delete-branch')));
    });

    test('requires DECISIONS and VISION sync when decisions change', () {
      expect(text, contains('[docs/DECISIONS.md]'));
      expect(text, contains('[docs/VISION.md]'));
    });

    test('requires a builder tag, a split, and the process merge gate', () {
      expect(text, contains('## Builder tag and split'));
      expect(text, contains('**Cursor** or **Claude**'));
      expect(text, contains('split proposal'));
      expect(text, contains('Builders never merge'));
      expect(text, contains('ship it'));
      expect(text, contains('required checks are green'));
    });

    test('Cursor is paused, in the skill and the agent docs', () {
      const paused = '**Cursor (now Grok Build) is paused**';
      expect(text, contains(paused));
      expect(text, contains('When Cursor is back, these apply again'));
      expect(File('AGENTS.md').readAsStringSync(), contains(paused));
      final claude = File('CLAUDE.md').readAsStringSync();
      expect(claude, contains('Cursor (now Grok Build) is paused'));

      for (final doc in [text, File('AGENTS.md').readAsStringSync(), claude]) {
        expect(doc, isNot(contains('Cursor cloud agent')));
        expect(doc, isNot(contains('--force-with-lease')));
        expect(doc, isNot(contains('Cursor catch-up')));
      }
      expect(text, isNot(contains('The Release workflow')));
      expect(text, isNot(contains('There is no ruleset')));
    });

    test('waits for Claude Code review and never merges on its own', () {
      final block = loopBlock();
      const steps = [
        'open PR',
        'automatic Claude Code review',
        'resolve findings',
        "Phil's ship request",
        'merge',
        'Done',
      ];
      final positions = [for (final step in steps) block.indexOf(step)];
      expect(positions, isNot(contains(-1)));
      expect(positions, orderedEquals([...positions]..sort()));

      expect(
        text,
        contains(
          'After opening the PR, let the Claude Code review run and resolve '
          'its findings before calling the PR ready; never merge.',
        ),
      );
    });
  });
}
