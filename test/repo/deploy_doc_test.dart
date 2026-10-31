import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KIN-83 preview deploy docs', () {
    late String deploy;
    late String decisions;
    late String roadmap;
    late String whatsNew;
    late String agents;
    late String vision;

    setUpAll(() {
      deploy = File('docs/DEPLOY.md').readAsStringSync();
      decisions = File('docs/DECISIONS.md').readAsStringSync();
      roadmap = File('docs/ROADMAP.md').readAsStringSync();
      whatsNew = File('docs/WHATS_NEW.md').readAsStringSync();
      agents = File('AGENTS.md').readAsStringSync();
      vision = File('docs/VISION.md').readAsStringSync();
    });

    test('DEPLOY.md names the preview shape and the operator gates', () {
      for (final phrase in [
        'VERCEL_KINDLING_TOKEN',
        'VERCEL_ORG_ID',
        'VERCEL_PROJECT_ID',
        'kindling-preview.vercel.app',
        'git.deploymentEnabled',
        'Deployment Protection Exception',
        'x-vercel-protection-bypass',
        'guest',
        'kindling-prod-7eded',
        'referrer',
        'KIN-58',
        'KIN-94',
        'KIN-67',
        'KIN-68',
        'KIN-73',
        'KIN-87',
        'disconnect',
        'first deployment',
        'kindling-bice.vercel.app',
        'all deployments',
      ]) {
        expect(deploy, contains(phrase), reason: phrase);
      }
    });

    test('DEPLOY.md does not name a token to create or a secret value', () {
      expect(deploy, isNot(contains('maestro7')));
      expect(deploy, isNot(contains('@gmail')));
      expect(deploy, isNot(contains('--prod')));
      expect(
        RegExp(
          r'(?<![A-Za-z0-9_])VERCEL_TOKEN(?![A-Za-z0-9_])',
        ).hasMatch(deploy),
        isFalse,
      );
      expect(
        RegExp(r'(?:sk_|ghp_|vercel_)[A-Za-z0-9+/=]{16,}').hasMatch(deploy),
        isFalse,
      );
    });

    test('DECISIONS records the 2026-10-28 preview deploy', () {
      const heading =
          '## 2026-10-28 — Preview deploys to Vercel with a stable alias';
      expect(decisions, contains(heading));
      final start = decisions.indexOf(heading);
      final end = decisions.indexOf('\n---', start);
      final entry = decisions.substring(start, end);
      expect(entry, contains('VERCEL_KINDLING_TOKEN'));
      expect(entry, contains('kindling-preview.vercel.app'));
      expect(entry, contains('All yes.'));
      expect(
        decisions,
        contains(
          '## 2026-10-22 — Firebase stays the backend; Vercel hosts the web app',
        ),
      );
    });

    test('WHATS_NEW keeps the preview note on its ET date', () {
      const heading = '## 2026-10-28';
      final start = whatsNew.indexOf(heading);
      expect(start, isNot(-1));
      final next = whatsNew.indexOf('\n## ', start + heading.length);
      expect(next, greaterThan(start));
      final section = whatsNew.substring(start, next);
      expect(section, contains('**No user-visible change.**'));
      expect(whatsNew.indexOf('## 2026-10-29'), lessThan(start));
    });

    test(
      'ROADMAP leaves KIN-83 production blocked and moves next to KIN-107',
      () {
        final currentNext = roadmap
            .split('## Current next')
            .last
            .split('##')
            .first;
        expect(currentNext, contains('**Next:** KIN-107'));
        final row = roadmap
            .split('\n')
            .firstWhere(
              (line) => line.startsWith('| 14 |') && line.contains('KIN-83'),
            );
        expect(row, contains('previews are on main'));
        expect(row, contains('blocked by KIN-58 and KIN-94'));
        expect(row, isNot(contains('**Done**')));
        expect(row, isNot(contains('in review')));
      },
    );

    test('AGENTS.md points at the deploy doc', () {
      expect(agents, contains('docs/DEPLOY.md'));
    });

    test('VISION.md is unchanged on the preview alias', () {
      expect(vision, contains('Production goes live after security rules'));
      expect(vision, isNot(contains('kindling-preview')));
    });
  });
}
