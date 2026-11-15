import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the smoke command is the documented Kindling harness', () {
    final command = File('tool/smoke_web.sh').readAsStringSync();
    final smoke = File('tool/smoke/smoke.mjs').readAsStringSync();
    final skill = File(
      '.cursor/skills/agent-browser/SKILL.md',
    ).readAsStringSync();
    final agents = File('AGENTS.md').readAsStringSync();
    final deploy = File('docs/DEPLOY.md').readAsStringSync();
    final decisions = File('docs/DECISIONS.md').readAsStringSync();

    expect(command, contains('Smoking local build/web'));
    expect(command, contains('Smoking preview'));
    expect(command, contains('npm test'));
    expect(command, contains('node tool/smoke/smoke.mjs'));
    expect(command, contains('VERCEL_AUTOMATION_BYPASS_SECRET is unset'));
    expect(
      command,
      isNot(contains('echo "\$VERCEL_AUTOMATION_BYPASS_SECRET"')),
    );
    expect(command, isNot(contains('echo \$VERCEL_AUTOMATION_BYPASS_SECRET')));

    expect(smoke, contains('passes: 2'));
    expect(smoke, contains('finishQuizForXp'));
    expect(smoke, contains('75 XP'));
    expect(smoke, contains('newContext'));
    expect(smoke, contains('x-vercel-protection-bypass'));
    expect(smoke, contains('x-vercel-set-bypass-cookie'));
    expect(smoke, contains('flt-semantics-placeholder'));
    expect(smoke, contains('webkit.txt'));
    expect(smoke, contains('/assets/nope.json'));
    expect(smoke, isNot(contains('recordHar')));
    expect(smoke, isNot(contains('tracing.start')));
    expect(smoke, isNot(contains('console.log(process.env')));

    expect(skill, contains('tool/smoke_web.sh'));
    expect(skill, contains('superseded'));
    expect(agents, contains('tool/smoke_web.sh'));
    expect(deploy, contains('VERCEL_AUTOMATION_BYPASS_SECRET'));
    expect(
      decisions,
      contains('## 2026-10-29 — Browser smoke for the Flutter web app'),
    );
  });
}
