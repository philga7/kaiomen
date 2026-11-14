import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  String workflow() =>
      File('.github/workflows/claude-review.yml').readAsStringSync();

  group('claude-review.yml', () {
    test('allows exactly cursor[bot], claude[bot], and github-actions[bot], never a star', () {
      final match = RegExp(r'allowed_bots:\s*"([^"]*)"').firstMatch(workflow());

      expect(match, isNotNull);
      final bots = match!.group(1)!.split(',').map((bot) => bot.trim()).toList()
        ..sort();
      expect(bots, ['claude[bot]', 'cursor[bot]', 'github-actions[bot]']);
      expect(match.group(1), isNot(contains('*')));
    });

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

    test('pins the review model once', () {
      final text = workflow();
      final opusCount = '--model claude-opus-5-5'.allMatches(text).length;

      expect(opusCount, 1);
      expect(text, isNot(contains('claude-sonnet-5-5')));
    });

    test('triggers on pull request updates only', () {
      final lines = workflow().split('\n');

      expect(
        lines,
        containsAll([
          '  pull_request:',
          '    types: [opened, synchronize, reopened, ready_for_review]',
        ]),
      );
      expect(lines.join('\n'), isNot(contains('edited')));
      final typesLine = lines.firstWhere(
        (line) => line.trim().startsWith('types:'),
        orElse: () => '',
      );
      expect(typesLine, isNot(contains('edited')));
      expect(lines, isNot(contains('  issue_comment:')));
      expect(lines, isNot(contains('  pull_request_review_comment:')));
      expect(lines, isNot(contains('  issues:')));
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
      'the review job allows only inline comments and gh pr/issue view tools',
      () {
        final lines = workflow().split('\n').map((line) => line.trim());
        const allowed =
            '--allowedTools "Read,mcp__github_inline_comment__create_inline_comment,Bash(gh pr comment:*),Bash(gh pr diff:*),Bash(gh pr view:*),Bash(gh issue view:*)"';

        expect(lines.where((line) => line == allowed).length, 1);
      },
    );

    test('grants only the needed permissions', () {
      final text = workflow();

      for (final permission in [
        'contents: read',
        'pull-requests: write',
        'id-token: write',
      ]) {
        expect(text, contains(permission));
      }
      expect(text, isNot(contains('issues: write')));
      expect(text, isNot(contains('contents: write')));
    });

    test('additional_permissions block scopes app token overrides', () {
      final text = workflow();

      expect(text, contains('additional_permissions:'));
      expect(text, contains('contents: read'));
      expect(text, contains('pull_requests: write'));
      expect(text, contains('issues: read'));
    });

    test('review prompt two-pass with acceptance criteria and CLAUDE.md', () {
      final text = workflow();

      expect(text, contains('Pass 1'));
      expect(text, contains('Pass 2'));
      expect(text, contains('do not invent criteria'));
      expect(text, contains('When reviewing a PR'));
      expect(text, contains('gh pr comment'));
    });

    test(
      'the review job disallows pushing, committing, merging, and editing',
      () {
        final lines = workflow().split('\n').map((line) => line.trim());
        const disallowed =
            '--disallowedTools "Edit,Write,NotebookEdit,Bash(git add),Bash(git add:*),Bash(git commit),Bash(git commit:*),Bash(git push),Bash(git push:*),Bash(gh pr merge:*),Bash(gh pr review:*),Bash(gh pr edit),Bash(gh pr edit:*),Bash(gh issue comment:*),Bash(gh issue create:*)"';

        expect(lines.where((line) => line == disallowed).length, 1);
      },
    );

    test('the review job times out and cancels superseded runs', () {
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
        1,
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
    test('records the Claude review decision entry', () {
      final text = File('docs/DECISIONS.md').readAsStringSync();
      final review = text.indexOf(
        '## 2026-10-22 — Claude Code reviews pull requests before Phil ships',
      );

      expect(review, isNot(-1));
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
