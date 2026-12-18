import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KIN-83 / KIN-155 deploy docs', () {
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

    test('DEPLOY.md names the Cloudflare shape and the operator gates', () {
      for (final phrase in [
        'kaiomen-web',
        'wrangler.jsonc',
        'web/_headers',
        'wrangler@4.173.1',
        'CLOUDFLARE_API_TOKEN',
        'CLOUDFLARE_ACCOUNT_ID',
        'CF_ACCESS_CLIENT_ID',
        'CF_ACCESS_CLIENT_SECRET',
        'kaiomen-ci-smoke',
        'Kaiomen CI smoke',
        'Protect all Workers',
        'Access before any address',
        'Workers Builds is not connected',
        'pr-<N>-kaiomen-web.maestro7.workers.dev',
        'main-kaiomen-web.maestro7.workers.dev',
        'preview-cleanup.yml',
        'deploy-web.yml',
        'gh workflow run deploy-web.yml',
        'wrangler@4.173.1 rollback',
        'single-page-application',
        'guest',
        'kindling-prod-7eded',
        'referrer',
        'KIN-58',
        'KIN-94',
        'KIN-67',
        'KIN-68',
        'KIN-73',
        'KIN-156',
        'kindling.informedcrew.com',
        'kaiomen.informedcrew.com',
        'PRODUCTION_DEPLOY',
        'KIN-103',
        'KIN-137',
        'ubuntu-24.04',
        'VERCEL_AUTOMATION_BYPASS_SECRET',
      ]) {
        expect(deploy, contains(phrase), reason: phrase);
      }
    });

    test('DEPLOY.md does not name a token to create or a secret value', () {
      expect(deploy, isNot(contains('maestro7@')));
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
      expect(RegExp(r'[0-9a-f]{32}').hasMatch(deploy), isFalse);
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

    test('ROADMAP marks KIN-83 Done and leaves no KIN-75 item as next', () {
      final currentNext = roadmap
          .split('## Current next')
          .last
          .split('##')
          .first;
      expect(currentNext, contains('**Next:** none in KIN-75'));
      expect(currentNext, contains('[KIN-95]'));
      expect(currentNext, contains('is **Done**'));
      final row = roadmap
          .split('\n')
          .firstWhere(
            (line) => line.startsWith('| 14 |') && line.contains('KIN-83'),
          );
      expect(row, contains('**Done**'));
      expect(row, contains('KIN-94'));
    });

    test('DEPLOY.md describes the KIN-156 cutover', () {
      for (final phrase in [
        'The production address is `https://kaiomen.informedcrew.com`',
        'Custom Domain',
        'Workers Routes',
        'has no `routes`',
        'destination type `worker`',
        '301',
        'Redirect Rules',
        'keeping the path',
        'https://kaiomen.informedcrew.com/*',
        'authorized domains',
      ]) {
        expect(deploy, contains(phrase), reason: phrase);
      }
      expect(deploy, isNot(contains('until [KIN-156]')));
      final signIn = deploy.split('## Sign-in').last.split('\n## ').first;
      expect(signIn, contains('kaiomen.informedcrew.com'));
      final beforePublic = deploy
          .split('## Before a public production deploy')
          .last
          .split('\n## ')
          .first;
      expect(beforePublic, contains('kaiomen.informedcrew.com'));
      expect(beforePublic, contains('https://kaiomen.informedcrew.com/*'));
    });

    test('ROADMAP and VISION name the new production host (KIN-156)', () {
      final row = roadmap
          .split('\n')
          .firstWhere(
            (line) => line.startsWith('| 12 |') && line.contains('KIN-156'),
          );
      expect(row, contains('kaiomen.informedcrew.com'));
      expect(row, isNot(contains('Blocked by KIN-155')));
      expect(
        vision,
        contains('The production host is `kaiomen.informedcrew.com`'),
      );
    });

    test('WHATS_NEW tells readers the address moved (KIN-156)', () {
      expect(whatsNew, contains('kaiomen.informedcrew.com'));
      expect(whatsNew, contains('start fresh'));
    });

    test('DECISIONS and ROADMAP record KIN-160', () {
      expect(decisions, contains('browse/KIN-160'));
      expect(roadmap, contains('browse/KIN-160'));
    });

    test('AGENTS.md points at the deploy doc', () {
      expect(agents, contains('docs/DEPLOY.md'));
    });

    test(
      'VISION.md records the guest-only launch and keeps the preview alias out',
      () {
        expect(vision, contains('kaiomen.informedcrew.com'));
        expect(vision, contains('kindling.informedcrew.com'));
        expect(vision, contains('guest-only'));
        expect(vision, contains('Hive-local'));
        expect(vision, contains('sample Big Story'));
        expect(vision, contains('Cloudflare Access'));
        expect(vision, isNot(contains('kindling-preview')));
        expect(vision, isNot(contains('workers.dev')));
        expect(
          vision,
          isNot(contains('Production goes live after security rules')),
        );
      },
    );
  });
}
