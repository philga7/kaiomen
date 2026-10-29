import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('preview.yml', () {
    late String preview;
    late String ciFlutterVersion;

    setUpAll(() {
      preview = File('.github/workflows/preview.yml').readAsStringSync();
      final ci = File('.github/workflows/ci.yml').readAsStringSync();
      final match = RegExp(
        r'^\s*flutter-version:\s*(\S+)\s*$',
        multiLine: true,
      ).firstMatch(ci);
      expect(match, isNotNull, reason: 'ci.yml must pin flutter-version');
      ciFlutterVersion = match!.group(1)!;
    });

    test('is workflow_call with only the Kindling Vercel secrets', () {
      expect(preview, contains('workflow_call'));
      for (final name in [
        'VERCEL_KINDLING_TOKEN',
        'VERCEL_ORG_ID',
        'VERCEL_PROJECT_ID',
      ]) {
        expect(preview, contains(name));
        expect(
          RegExp(
            '$name:\\s*\\n\\s*required:\\s*true',
            multiLine: true,
          ).hasMatch(preview),
          isTrue,
          reason: name,
        );
      }
      expect(
        RegExp(
          r'VERCEL_\w+',
        ).allMatches(preview).map((m) => m.group(0)).toSet(),
        {'VERCEL_KINDLING_TOKEN', 'VERCEL_ORG_ID', 'VERCEL_PROJECT_ID'},
      );
    });

    test('grants read and pull-request comment permissions', () {
      expect(preview, contains('contents: read'));
      expect(preview, contains('pull-requests: write'));
    });

    test('cancels superseded preview runs for the same PR or ref', () {
      expect(preview, contains('github.event.pull_request.number'));
      expect(preview, contains('github.ref'));
      expect(preview, contains('cancel-in-progress: true'));
    });

    test('matches CI Flutter setup', () {
      expect(preview, contains('subosito/flutter-action@v2.23.0'));
      expect(preview, contains('channel: stable'));
      expect(preview, contains('flutter-version: $ciFlutterVersion'));
    });

    test('builds Flutter web and deploys with the pinned Vercel CLI', () {
      for (final needle in [
        'flutter pub get',
        'flutter build web --release',
        'npm install -g vercel@65.5.0',
        'vercel pull --yes --environment=preview',
        'vercel build',
        'vercel deploy --prebuilt',
        'api.vercel.com/v2/deployments/',
        'kindling-preview.vercel.app',
      ]) {
        expect(preview, contains(needle), reason: needle);
      }
    });

    test('deploys preview archives without production flags', () {
      final deployLine = preview
          .split('\n')
          .singleWhere(
            (line) =>
                line.contains('vercel deploy') &&
                line.contains('--prebuilt') &&
                line.contains('--archive=tgz') &&
                line.contains('--yes'),
          );
      expect(deployLine, contains('--environment=preview'));
      expect(deployLine, contains('--token="\$VERCEL_KINDLING_TOKEN"'));
      expect(preview, isNot(contains('--prod')));
      expect(preview, isNot(contains('environment=production')));
      expect(preview, contains(r'^https://[A-Za-z0-9.-]+\.vercel\.app$'));
    });

    test(
      'passes the Kindling token on CLI flags and org or project via job env',
      () {
        final jobEnvStart = preview.indexOf('\n    env:\n');
        final stepsStart = preview.indexOf('\n    steps:\n');
        expect(jobEnvStart, greaterThan(-1));
        expect(stepsStart, greaterThan(jobEnvStart));
        final jobEnv = preview.substring(jobEnvStart, stepsStart);
        expect(
          jobEnv,
          contains('VERCEL_ORG_ID: \${{ secrets.VERCEL_ORG_ID }}'),
        );
        expect(
          jobEnv,
          contains('VERCEL_PROJECT_ID: \${{ secrets.VERCEL_PROJECT_ID }}'),
        );
        expect(jobEnv, isNot(contains('VERCEL_KINDLING_TOKEN')));
        expect(preview, isNot(contains(r'--token=${{ secrets.')));
        expect(
          RegExp(r'secrets\.VERCEL_TOKEN(?!_)').hasMatch(preview),
          isFalse,
        );
        expect(
          RegExp(
            RegExp.escape(
              'VERCEL_KINDLING_TOKEN: \${{ secrets.VERCEL_KINDLING_TOKEN }}',
            ),
          ).allMatches(preview).length,
          4,
        );

        final commands = preview
            .split('\n')
            .where(
              (line) =>
                  line.contains('vercel pull') ||
                  line.contains('vercel build') ||
                  line.contains('vercel deploy'),
            );
        expect(commands.length, 3);
        for (final line in commands) {
          expect(
            line,
            contains('--token="\$VERCEL_KINDLING_TOKEN"'),
            reason: line,
          );
        }
        expect(preview, isNot(contains('vercel alias set')));
        expect(preview, contains('teamId=\${VERCEL_ORG_ID}'));
        expect(preview, contains('Authorization: Bearer \$VERCEL_KINDLING_TOKEN'));
        expect(preview, contains('PREVIEW_URL: \${{ steps.deploy.outputs.url }}'));
      },
    );

    test('does not leak secrets in logs or debug modes', () {
      final vercelSecretNames = [
        'VERCEL_KINDLING_TOKEN',
        'VERCEL_ORG_ID',
        'VERCEL_PROJECT_ID',
      ];
      for (final line in preview.split('\n')) {
        if (line.contains('echo')) {
          for (final name in vercelSecretNames) {
            expect(line, isNot(contains(name)), reason: line);
          }
        }
        expect(line, isNot(contains('set -x')));
        expect(line, isNot(contains('--debug')));
        if (line.contains('cat ')) {
          expect(line, isNot(contains('.vercel')));
          expect(line, isNot(contains('.env')));
        }
      }
    });

    test('updates a sticky pull-request preview comment', () {
      expect(preview, contains("github.event_name == 'pull_request'"));
      expect(preview, contains('<!-- kindling-preview -->'));
      expect(
        preview,
        contains(
          '.user.login == "github-actions[bot]" and (.body | startswith("<!-- kindling-preview -->"))',
        ),
      );
      expect(preview, contains('whichever preview finished last'));
      expect(preview, contains('gh api'));
      expect(preview, contains('https://kindling-preview.vercel.app'));
      final comment = preview.indexOf('name: Comment on pull request');
      final alias = preview.indexOf('name: Point stable alias');
      expect(comment, greaterThan(-1));
      expect(alias, greaterThan(comment));
      final deploy = preview.indexOf('id: deploy');
      expect(deploy, greaterThan(-1));
      expect(comment, greaterThan(deploy));
    });
  });

  group('ci.yml', () {
    late List<String> lines;
    late String text;

    setUpAll(() {
      lines = File('.github/workflows/ci.yml').readAsLinesSync();
      text = lines.join('\n');
    });

    test('pull_request triggers include opened, synchronize, and reopened', () {
      expect(text, contains('types: [opened, synchronize, reopened]'));
    });

    test('calls the preview workflow after analyze with fork guard', () {
      expect(text, contains('uses: ./.github/workflows/preview.yml'));
      final analyzeJob = lines.indexWhere(
        (line) => line.trim() == 'name: KIN analyze & test (Flutter)',
      );
      expect(analyzeJob, isNot(-1));
      final previewJob = lines.indexWhere(
        (line) => line.trim().startsWith('preview:'),
      );
      expect(previewJob, isNot(-1));
      final previewJobSection = lines.skip(previewJob).take(15).join('\n');
      expect(previewJobSection, contains('needs: test'));
      expect(
        lines.map((line) => line.trim()),
        contains(
          "if: github.workflow == 'CI' && github.actor != 'dependabot[bot]' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)",
        ),
      );
    });

    test('passes Vercel secrets and comment permissions to preview', () {
      for (final needle in [
        'VERCEL_KINDLING_TOKEN: \${{ secrets.VERCEL_KINDLING_TOKEN }}',
        'VERCEL_ORG_ID: \${{ secrets.VERCEL_ORG_ID }}',
        'VERCEL_PROJECT_ID: \${{ secrets.VERCEL_PROJECT_ID }}',
        'contents: read',
        'pull-requests: write',
      ]) {
        expect(text, contains(needle), reason: needle);
      }
    });

    test('still does not deploy or upload artifacts from CI', () {
      expect(text, isNot(contains('firebase deploy')));
      expect(text, isNot(contains('upload-artifact')));
      expect(text, isNot(contains('--prod')));
    });
  });

  group('release.yml', () {
    test(
      'validate job grants pull-requests write for the nested preview job',
      () {
        final lines = File('.github/workflows/release.yml').readAsLinesSync();
        final validate = lines.indexWhere((line) => line.trim() == 'validate:');
        final releaseJob = lines.indexWhere(
          (line) => line.trim() == 'release:',
        );
        expect(validate, isNot(-1));
        expect(releaseJob, greaterThan(validate));
        final section = lines
            .skip(validate)
            .take(releaseJob - validate)
            .join('\n');
        expect(section, contains('uses: ./.github/workflows/ci.yml'));
        expect(section, contains('contents: read'));
        expect(section, contains('pull-requests: write'));
      },
    );
  });
}
