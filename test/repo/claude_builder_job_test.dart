import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String claude;
  late String ci;
  late String buildJob;

  setUpAll(() {
    claude = File('.github/workflows/claude.yml').readAsStringSync();
    ci = File('.github/workflows/ci.yml').readAsStringSync();
    final build = claude.indexOf('\n  build:\n');
    expect(build, greaterThan(-1));
    buildJob = claude.substring(build);
  });

  test('installs the CI Flutter pin and pub get before Claude', () {
    final pin = RegExp(r'flutter-version:\s*(\S+)').firstMatch(ci)!.group(1);
    final actionUses = RegExp(
      r'subosito/flutter-action@(\S+)',
    ).firstMatch(ci)!.group(0);

    expect(buildJob, contains(actionUses!));
    expect(buildJob, contains('flutter-version: $pin'));

    final pubGet = buildJob.indexOf('run: flutter pub get');
    final claudeAction = buildJob.indexOf('anthropics/claude-code-action@v1');
    expect(pubGet, greaterThan(-1));
    expect(claudeAction, greaterThan(pubGet));
  });

  test('allows analyze, test, and gh pr create, and disallows merge', () {
    const expectedAllowed =
        'Read,Edit,Write,Glob,Grep,Bash(flutter analyze:*),Bash(flutter analyze),Bash(flutter test:*),Bash(flutter test),Bash(gh pr create:*),Bash(gh pr edit),Bash(gh pr edit:*),Bash(gh pr view:*),Bash(gh pr comment:*),Bash(gh pr checks:*),Bash(gh pr diff:*),Bash(gh issue view:*),Bash(gh issue comment:*),Bash(gh run view:*),Bash(gh run list:*),Bash(git add),Bash(git add:*),Bash(git commit),Bash(git commit:*),Bash(git push origin HEAD),Bash(git push -u origin HEAD),Bash(git status:*),Bash(git diff:*),Bash(git log:*),Bash(git show:*)';
    const expectedDisallowed =
        'Bash(git push),Bash(git push origin main),Bash(git push origin main:*),Bash(git push -u origin main),Bash(git push -u origin main:*),Bash(git push origin HEAD:main),Bash(git push origin HEAD:main:*),Bash(git push --force),Bash(git push --force:*),Bash(git push -f),Bash(git push -f:*),Bash(git push --force-with-lease),Bash(git push --force-with-lease:*),Bash(git push origin --force),Bash(git push origin --force:*),Bash(git push origin -f),Bash(git push origin -f:*),Bash(git push origin +main),Bash(git push origin +main:*),Bash(git push origin HEAD:refs/heads/main),Bash(git push origin HEAD:refs/heads/main:*),Bash(git push origin HEAD --force),Bash(git push origin HEAD --force:*),Bash(git push -u origin HEAD --force),Bash(git push -u origin HEAD --force:*),Bash(git push --delete),Bash(git push --delete:*),Bash(gh pr merge:*),Bash(gh pr review:*),Bash(gh issue create:*),Bash(curl:*),Bash(wget:*),Bash(npx:*),Bash(npm:*),Bash(flutter pub add:*),Bash(flutter pub upgrade:*),Bash(flutter build web:*),Bash(flutter build web),Bash(gh secret:*)';

    final allowed = _claudeArg(buildJob, 'allowedTools');
    final disallowed = _claudeArg(buildJob, 'disallowedTools');

    expect(allowed, expectedAllowed);
    expect(disallowed, expectedDisallowed);
    expect(allowed, isNot(contains('Bash(git push:*)')));
    expect(allowed, isNot(contains('flutter build web')));
    expect(allowed, isNot(contains('gh pr merge')));
  });

  test('opens the pull request as claude[bot] with the existing app token', () {
    expect(
      buildJob,
      contains(
        r'claude_code_oauth_token: ${{ secrets.CLAUDE_CODE_OAUTH_TOKEN }}',
      ),
    );
    expect(buildJob, isNot(contains('anthropic_api_key')));
    expect(buildJob, isNot(contains('github_token:')));
    expect(buildJob, contains('track_progress: true'));
    expect(buildJob, contains('gh pr create'));
    expect(buildJob, contains('claude[bot]'));
    expect(buildJob, contains('--append-system-prompt'));

    const permissions = [
      'contents: write',
      'pull-requests: write',
      'issues: write',
      'id-token: write',
      'actions: read',
    ];
    final steps = buildJob.indexOf('\n    steps:\n');
    final header = buildJob.substring(0, steps);
    for (final permission in permissions) {
      expect(header, contains(permission));
    }
    expect(header, isNot(contains('contents: read')));
    expect(claude, isNot(contains('secrets.VERCEL_')));
    expect(claude, isNot(contains('secrets.CLOUDFLARE_')));
    expect(claude, isNot(contains('secrets.CF_ACCESS_')));
  });
}

String _claudeArg(String job, String name) {
  final match = RegExp('--$name "([^"]*)"').firstMatch(job);
  expect(match, isNotNull, reason: name);
  return match!.group(1)!;
}
