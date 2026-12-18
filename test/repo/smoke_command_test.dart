import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the smoke command is the documented Kaiomen harness', () {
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
    expect(
      command,
      contains('CF_ACCESS_CLIENT_ID or CF_ACCESS_CLIENT_SECRET is unset'),
    );
    for (final line in command.split('\n')) {
      if (line.contains('echo')) {
        expect(line, isNot(contains(r'$CF_ACCESS_CLIENT')), reason: line);
      }
    }
    expect(command, isNot(contains('VERCEL')));

    expect(smoke, contains('passes: 2'));
    expect(smoke, contains('finishQuizForXp'));
    expect(smoke, contains('75 XP'));
    expect(smoke, contains('newContext'));
    // The Access service token goes only to the preview's own origin, as
    // headers, never in a URL (KIN-155).
    expect(smoke, contains('CF-Access-Client-Id'));
    expect(smoke, contains('CF-Access-Client-Secret'));
    expect(smoke, contains('context.route('));
    // Cloudflare Previews run a no-op Worker script, so the SPA fallback only
    // answers requests that navigate the way a browser does.
    expect(smoke, contains("'Sec-Fetch-Mode': 'navigate'"));
    expect(smoke, contains('sameOrigin('));
    expect(smoke, isNot(contains('x-vercel')));
    expect(smoke, isNot(contains('VERCEL')));
    expect(smoke, isNot(contains('searchParams.set(')));
    expect(smoke, contains('flt-semantics-placeholder'));
    expect(smoke, contains('webkit.txt'));
    expect(smoke, contains('/assets/nope.json'));
    expect(smoke, isNot(contains('recordHar')));
    expect(smoke, isNot(contains('tracing.start')));
    expect(smoke, isNot(contains('console.log(process.env')));

    expect(skill, contains('tool/smoke_web.sh'));
    expect(skill, contains('superseded'));
    expect(agents, contains('tool/smoke_web.sh'));
    expect(deploy, contains('CF_ACCESS_CLIENT_ID'));
    expect(deploy, contains('CF_ACCESS_CLIENT_SECRET'));
    expect(
      decisions,
      contains('## 2026-10-29 — Browser smoke for the Flutter web app'),
    );
  });
}
