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

    test('is workflow_call with only the Cloudflare token secret', () {
      expect(preview, contains('workflow_call'));
      expect(
        RegExp(
          r'CLOUDFLARE_API_TOKEN:\s*\n\s*required:\s*false',
          multiLine: true,
        ).hasMatch(preview),
        isTrue,
      );
      expect(preview, contains(r'vars.CLOUDFLARE_ACCOUNT_ID'));
      expect(preview, isNot(contains('secrets.CLOUDFLARE_ACCOUNT_ID')));
      expect(preview, isNot(contains('VERCEL')));
      expect(preview, isNot(contains('vercel')));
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

    test('deploys the web build from CI without installing Flutter', () {
      // CI pins Flutter; preview never builds, so it never installs it.
      expect(ciFlutterVersion, isNotEmpty);
      expect(preview, isNot(contains('subosito/flutter-action')));
      expect(preview, isNot(contains('flutter build web')));
      expect(preview, isNot(contains('flutter pub get')));
      final download = preview.indexOf('actions/download-artifact@v4');
      expect(download, greaterThan(-1));
      final step = preview.substring(download, download + 120);
      expect(step, contains('name: web-build'));
      expect(step, contains('path: build/web'));
      expect(preview, isNot(contains('upload-artifact')));
    });

    test(
      'deploys a named Preview with pinned Wrangler',
      () {
        for (final needle in [
          'npx --yes wrangler@4.173.1 preview --name "\$PREVIEW_NAME"',
          'WRANGLER_OUTPUT_FILE_PATH=',
          "WRANGLER_SEND_METRICS: 'false'",
        ]) {
          expect(preview, contains(needle), reason: needle);
        }
        // A pull request gets pr-<N>; a push to main gets main.
        expect(preview, contains(r'name="pr-${PR_NUMBER}"'));
        expect(preview, contains('name="main"'));
        expect(preview, isNot(contains('wrangler deploy')));
        expect(preview, isNot(contains('wrangler versions deploy')));
        expect(preview, isNot(contains('--prod')));
        expect(preview, isNot(contains('environment=production')));
      },
    );

    test('uses the same setup-node major as the other workflows', () {
      expect(preview, contains('actions/setup-node@v7'));
      expect(preview, isNot(contains('actions/setup-node@v4')));
    });

    test('reads the Preview URL from Wrangler output and checks its host', () {
      expect(preview, contains('select(.type == "preview")'));
      expect(preview, contains('.preview_urls[]?'));
      expect(
        preview,
        contains(
          r'^https://${PREVIEW_NAME}-kaiomen-web\.maestro7\.workers\.dev$',
        ),
      );
      expect(
        preview,
        contains('PREVIEW_URL: \${{ steps.deploy.outputs.url }}'),
      );
    });

    test('no token or no Preview URL is a notice, not a failed job', () {
      expect(preview, contains('continue-on-error: true'));
      expect(preview, contains('::notice::'));
      expect(preview, contains('wrangler preview failed for'));
      // Preview URLs are on since 2026-12-18; a run with no URL has another cause.
      expect(preview, isNot(contains('stay off until Cloudflare Access')));
      final downloadAt = preview.indexOf('actions/download-artifact@v4');
      expect(downloadAt, greaterThan(-1));
      final beforeDownload = preview.substring(downloadAt - 180, downloadAt);
      expect(beforeDownload, isNot(contains('continue-on-error')));
      final deployAt = preview.indexOf('id: deploy');
      expect(deployAt, greaterThan(-1));
      final deployStep = preview.substring(deployAt, deployAt + 200);
      expect(deployStep, contains('continue-on-error: true'));
    });

    test('does not leak secrets in logs or debug modes', () {
      for (final line in preview.split('\n')) {
        if (line.contains('echo') || line.contains('printf')) {
          expect(line, isNot(contains('CLOUDFLARE_API_TOKEN}')), reason: line);
          expect(line, isNot(contains(r'$CLOUDFLARE_API_TOKEN')), reason: line);
        }
        expect(line, isNot(contains('set -x')));
        expect(line, isNot(contains('--debug')));
      }
      expect(preview, isNot(contains(r'--token=${{ secrets.')));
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
      expect(preview, contains('behind Cloudflare Access'));
      expect(preview, contains('guest-only'));
      expect(preview, contains('gh api'));
      final comment = preview.indexOf('name: Comment on pull request');
      final deploy = preview.indexOf('id: deploy');
      expect(comment, greaterThan(deploy));
      expect(deploy, greaterThan(-1));
    });

    test('publishes the preview URL and the sha CI stamped', () {
      expect(preview, contains('outputs:'));
      expect(preview, contains('value: \${{ jobs.deploy.outputs.url }}'));
      expect(preview, contains('value: \${{ jobs.deploy.outputs.sha }}'));
      // CI stamps version.json with GITHUB_SHA; preview reports the same sha.
      expect(preview, contains(r'''printf 'sha=%s\n' "$GITHUB_SHA"'''));
      expect(preview, isNot(contains('tool/write_web_build_sha.sh')));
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
          "if: github.workflow == 'CI' && needs.test.outputs.docs_only != 'true' && github.actor != 'dependabot[bot]' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)",
        ),
      );
    });

    test('passes the Cloudflare token and comment permissions to preview', () {
      for (final needle in [
        'CLOUDFLARE_API_TOKEN: \${{ secrets.CLOUDFLARE_API_TOKEN }}',
        'contents: read',
        'pull-requests: write',
      ]) {
        expect(text, contains(needle), reason: needle);
      }
      expect(text, isNot(contains('VERCEL')));
    });

    test('the analyze job does not deploy and never fails quietly', () {
      expect(text, isNot(contains('firebase deploy')));
      expect(text, isNot(contains('--prod')));
      final analyze = text.indexOf('name: KIN analyze & test (Flutter)');
      final preview = text.indexOf('\n  preview:');
      expect(analyze, greaterThan(-1));
      expect(preview, greaterThan(analyze));
      final analyzeJob = text.substring(analyze, preview);
      expect(analyzeJob, isNot(contains('wrangler')));
      expect(analyzeJob, isNot(contains('continue-on-error')));
    });

    test('runs an advisory web smoke after preview', () {
      expect(text, contains('name: Web smoke'));
      expect(text, contains('needs: preview'));
      expect(text, contains('continue-on-error: true'));
      expect(text, contains('tool/smoke_web.sh'));
      expect(
        text,
        contains('CF_ACCESS_CLIENT_ID: \${{ secrets.CF_ACCESS_CLIENT_ID }}'),
      );
      expect(
        text,
        contains(
          'CF_ACCESS_CLIENT_SECRET: \${{ secrets.CF_ACCESS_CLIENT_SECRET }}',
        ),
      );
      expect(text, contains('name: web-smoke'));
      expect(text, isNot(contains('actions: write')));
      for (final line in lines) {
        if (line.contains('echo')) {
          expect(line, isNot(contains('CF_ACCESS_CLIENT')), reason: line);
        }
      }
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
        expect(section, isNot(contains('actions: write')));
      },
    );
  });

  group('preview-cleanup.yml', () {
    late String cleanup;

    setUpAll(() {
      cleanup = File(
        '.github/workflows/preview-cleanup.yml',
      ).readAsStringSync();
    });

    test('deletes the pull request Preview when the pull request closes', () {
      expect(cleanup, contains('types: [closed]'));
      expect(
        cleanup,
        contains(
          'npx --yes wrangler@4.173.1 preview delete --name "\$PREVIEW_NAME" --skip-confirmation',
        ),
      );
      expect(
        cleanup,
        contains(r'PREVIEW_NAME: pr-${{ github.event.pull_request.number }}'),
      );
      expect(
        cleanup,
        contains(
          'github.event.pull_request.head.repo.full_name == github.repository',
        ),
      );
      expect(cleanup, contains('contents: read'));
      expect(cleanup, contains('actions/setup-node@v7'));
      // Same group as preview.yml, so a close cancels a running Preview
      // instead of racing it and leaving pr-N behind.
      expect(
        cleanup,
        contains(r'group: preview-${{ github.event.pull_request.number }}'),
      );
      expect(cleanup, contains('cancel-in-progress: true'));
      expect(cleanup, isNot(contains('pull_request_target')));
      expect(cleanup, isNot(contains('wrangler deploy')));
      expect(cleanup, isNot(contains('set -x')));
    });
  });
}
