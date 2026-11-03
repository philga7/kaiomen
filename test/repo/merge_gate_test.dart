import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String buildJob;

  setUpAll(() {
    final claude = File('.github/workflows/claude.yml').readAsStringSync();
    final build = claude.indexOf('\n  build:\n');
    expect(build, greaterThan(-1));
    buildJob = claude.substring(build);
  });

  test(
    'build job cannot merge, has no admin permission, and allows 100 turns',
    () {
      final allowed = _claudeArg(buildJob, 'allowedTools');
      expect(allowed, isNot(contains('gh pr merge')));

      final permissions = RegExp(
        r'    permissions:\n(?:      .+\n)+',
      ).firstMatch(buildJob);
      expect(permissions, isNotNull);
      expect(permissions!.group(0)!.toLowerCase(), isNot(contains('admin')));

      final turns = RegExp(r'--max-turns\s+(\d+)').firstMatch(buildJob);
      expect(turns, isNotNull, reason: '--max-turns');
      expect(int.parse(turns!.group(1)!), greaterThanOrEqualTo(100));
    },
  );

  test('the merge gate is process, and workflow edits stay with Cursor', () {
    final decisions = File('docs/DECISIONS.md').readAsStringSync();
    final claudeMd = File('CLAUDE.md').readAsStringSync();
    final roadmap = File('docs/ROADMAP.md').readAsStringSync();
    final whatsNew = File('docs/WHATS_NEW.md').readAsStringSync();

    expect(
      claudeMd,
      contains(
        'Never merge PRs or push to main. Open a PR and stop; Phil decides when it merges.',
      ),
    );
    expect(
      '$claudeMd\n$decisions',
      contains(
        'Anything under `.github/workflows` goes to Cursor, not Claude.',
      ),
    );

    for (final line in [
      'GitHub Free',
      'kindling Bot',
      'ship it',
      'No GitHub approval is required',
      'Claude pull requests squash',
      'Cursor pull requests rebase',
    ]) {
      expect(decisions, contains(line), reason: line);
    }

    expect(
      decisions,
      isNot(contains('require one approval of the most recent')),
    );
    expect(
      decisions,
      isNot(contains('approval rule belongs on that future ruleset')),
    );
    expect(roadmap, isNot(contains('ruleset API is 403')));

    expect(
      roadmap,
      contains('| To Do | 1 — Foundation | Data Layer | [KIN-1]'),
    );
    expect(
      roadmap,
      contains('| To Do | 1 — Foundation | Content Pipeline | [KIN-2]'),
    );
    expect(
      roadmap,
      isNot(contains('| **Active** | 1 — Foundation | Data Layer |')),
    );
    expect(
      roadmap,
      isNot(contains('| **Active** | 1 — Foundation | Content Pipeline |')),
    );

    for (final key in ['KIN-113', 'KIN-114', 'KIN-115', 'KIN-116', 'KIN-117']) {
      final row = roadmap
          .split('\n')
          .where((line) => line.contains('[$key]'))
          .join('\n');
      expect(row, contains('**Done**'), reason: key);
    }
    for (final key in ['KIN-118', 'KIN-119']) {
      final row = roadmap
          .split('\n')
          .where((line) => line.contains('[$key]'))
          .join('\n');
      expect(row, contains('**In Review**'), reason: key);
    }

    final start = whatsNew.indexOf('## 2026-11-03');
    expect(start, greaterThan(-1));
    final next = whatsNew.indexOf('\n## ', start + 1);
    final section = whatsNew.substring(
      start,
      next == -1 ? whatsNew.length : next,
    );
    expect(section, contains('**No user-visible change.**'));
  });
}

String _claudeArg(String job, String name) {
  final match = RegExp('--$name "([^"]*)"').firstMatch(job);
  expect(match, isNotNull, reason: name);
  return match!.group(1)!;
}
