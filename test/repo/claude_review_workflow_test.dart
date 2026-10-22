import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String workflow() =>
      File('.github/workflows/claude-review.yml').readAsStringSync();

  group('claude-review.yml', () {
    test('uses claude-code-action with OAuth token auth only', () {
      final text = workflow();

      expect(text, contains('anthropics/claude-code-action@v1'));
      expect(
        text,
        contains(
          r'claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}',
        ),
      );
      expect(text, isNot(contains('anthropic_api_key')));
    });

    test('pins the model on both jobs', () {
      final count = '--model claude-sonnet-5-5'.allMatches(workflow()).length;

      expect(count, 2);
    });

    test('triggers on PR updates and PR comments', () {
      final lines = workflow().split('\n');

      for (final trigger in [
        '  pull_request:',
        '    types: [opened, synchronize, reopened, ready_for_review]',
        '  issue_comment:',
        '  pull_request_review_comment:',
      ]) {
        expect(lines, contains(trigger));
      }
    });

    test('mention job runs only on @claude in non-draft PR comments', () {
      final lines = workflow().split('\n').map((line) => line.trim()).toList();
      final mentionName = lines.indexOf('name: claude-mention');

      expect(mentionName, isNot(-1));
      expect(lines.sublist(mentionName + 1, mentionName + 12), [
        'if: |',
        '(',
        "github.event_name == 'issue_comment' &&",
        'github.event.issue.pull_request &&',
        "contains(github.event.comment.body, '@claude') &&",
        'github.event.issue.draft != true',
        ') || (',
        "github.event_name == 'pull_request_review_comment' &&",
        "contains(github.event.comment.body, '@claude') &&",
        'github.event.pull_request.draft == false',
        ')',
      ]);
    });

    test('review job skips draft PRs', () {
      final lines = workflow().split('\n').map((line) => line.trim()).toList();
      final reviewName = lines.indexOf('name: claude-review');

      expect(reviewName, isNot(-1));
      expect(
        lines[reviewName + 1],
        "if: github.event_name == 'pull_request' && "
        'github.event.pull_request.draft == false',
      );
    });

    test(
      'both jobs allow only inline comments and gh pr comment/diff/view',
      () {
        final lines = workflow().split('\n').map((line) => line.trim());
        const allowed =
            '--allowedTools "mcp__github_inline_comment__create_inline_comment,'
            'Bash(gh pr comment:*),Bash(gh pr diff:*),Bash(gh pr view:*)"';

        expect(lines.where((line) => line == allowed).length, 2);
      },
    );

    test('grants only the needed permissions', () {
      final text = workflow();

      for (final permission in [
        'contents: read',
        'pull-requests: write',
        'issues: write',
        'id-token: write',
      ]) {
        expect(text, contains(permission));
      }
      expect(text, isNot(contains('contents: write')));
    });

    test('review prompt forbids approving and points at CLAUDE.md', () {
      final text = workflow();

      expect(text, contains('When reviewing a PR'));
      expect(text.toLowerCase(), contains('never approve'));
      expect(text, contains('gh pr comment'));
    });

    test('both jobs disallow pushing, committing, merging, and reviewing', () {
      final lines = workflow().split('\n').map((line) => line.trim());
      const disallowed =
          '--disallowedTools "Bash(git push:*),Bash(git commit:*),'
          'Bash(gh pr merge:*),Bash(gh pr review:*)"';

      expect(lines.where((line) => line == disallowed).length, 2);
    });

    test('both jobs time out; review cancels superseded runs', () {
      final lines = workflow().split('\n');

      for (final line in [
        '    timeout-minutes: 15',
        '    concurrency:',
        r'      group: claude-review-${{ github.event.pull_request.number }}',
        '      cancel-in-progress: true',
      ]) {
        expect(lines, contains(line));
      }
      expect(
        lines.where((line) => line == '    timeout-minutes: 15').length,
        2,
      );
    });
  });

  group('CLAUDE.md', () {
    test('holds the review contract and Kindling invariants', () {
      final text = File('CLAUDE.md').readAsStringSync();

      for (final needle in [
        '## When reviewing a PR',
        'never approves or merges',
        '~/.claude/CLAUDE.md',
        'Sabbath',
        'Hive',
        'docs/ROADMAP.md',
        'Jira wins',
      ]) {
        expect(text, contains(needle));
      }
    });
  });

  group('DECISIONS.md', () {
    test('records the Claude review decision as the newest entry', () {
      final text = File('docs/DECISIONS.md').readAsStringSync();
      final review = text.indexOf(
        '## 2026-10-22 — Claude Code reviews pull requests before Phil ships',
      );
      final previous = text.indexOf('## 2026-10-20');

      expect(review, isNot(-1));
      expect(previous, isNot(-1));
      expect(review, lessThan(previous));
      for (final needle in [
        'claude-sonnet-5-5',
        'CLAUDE_CODE_OAUTH_TOKEN',
        "Never merge without Phil's ship request.",
      ]) {
        expect(text, contains(needle));
      }
    });
  });
}
