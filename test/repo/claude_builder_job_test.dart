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
    final allowed = _claudeArg(buildJob, 'allowedTools');
    final disallowed = _claudeArg(buildJob, 'disallowedTools');

    expect(allowed, contains('Bash(flutter analyze:'));
    expect(allowed, contains('Bash(flutter test:'));
    expect(allowed, contains('Bash(gh pr create:'));
    expect(allowed, contains('Bash(git add:'));
    expect(allowed, contains('Bash(git commit:'));
    expect(allowed, contains('Bash(git push:'));
    expect(allowed, contains('Edit'));
    expect(allowed, contains('Write'));

    expect(disallowed, contains('Bash(gh pr merge:'));
    expect(disallowed, contains('Bash(gh pr review:'));
    expect(disallowed, contains('Bash(curl:'));
    expect(disallowed, contains('Bash(npx:'));
    expect(disallowed, contains('Bash(npm:'));
    expect(disallowed, contains('Bash(flutter pub add:'));
    expect(disallowed, contains('Bash(flutter pub upgrade:'));
    expect(disallowed, contains('Bash(flutter build web:'));
    expect(disallowed, contains('Bash(git push origin main'));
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

    const permissions = [
      'contents: write',
      'pull-requests: write',
      'issues: write',
      'id-token: write',
    ];
    final steps = buildJob.indexOf('\n    steps:\n');
    final header = buildJob.substring(0, steps);
    for (final permission in permissions) {
      expect(header, contains(permission));
    }
    expect(header, isNot(contains('contents: read')));
    expect(header, isNot(contains('actions: read')));
    expect(claude, isNot(contains('secrets.VERCEL_')));
  });
}

String _claudeArg(String job, String name) {
  final match = RegExp('--$name "([^"]*)"').firstMatch(job);
  expect(match, isNotNull, reason: name);
  return match!.group(1)!;
}
