import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = '${Directory.current.path}/tool/new_release_tag.sh';

  group('new release tag', () {
    late Directory dir;

    setUp(() {
      dir = Directory.systemTemp.createTempSync('kin-tags-');
    });

    tearDown(() {
      dir.deleteSync(recursive: true);
    });

    test('prints the one new 0.x tag', () {
      final before = _list(dir, 'before', ['refs/tags/v0.12.0']);
      final after = _list(dir, 'after', [
        'refs/tags/v0.12.0',
        'refs/tags/v0.13.0',
      ]);
      final result = Process.runSync(script, [before.path, after.path]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect((result.stdout as String).trim(), '0.13.0');
    });

    test('prints nothing when semantic-release did not tag', () {
      final tags = ['refs/tags/v0.12.0'];
      final before = _list(dir, 'before', tags);
      final after = _list(dir, 'after', tags);
      final result = Process.runSync(script, [before.path, after.path]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect((result.stdout as String).trim(), isEmpty);
    });

    test('stops when two tags appear in one release', () {
      final before = _list(dir, 'before', ['refs/tags/v0.12.0']);
      final after = _list(dir, 'after', [
        'refs/tags/v0.12.0',
        'refs/tags/v0.13.0',
        'refs/tags/v0.14.0',
      ]);
      final result = Process.runSync(script, [before.path, after.path]);
      expect(result.exitCode, 2);
    });
  });

  group('ci.yml release and production deploy', () {
    late String release;
    late String deploy;
    late String preview;
    late String ci;

    setUpAll(() {
      release = File('.github/workflows/ci.yml').readAsStringSync();
      deploy = File('.github/workflows/deploy-web.yml').readAsStringSync();
      preview = File('.github/workflows/preview.yml').readAsStringSync();
      ci = File('.github/workflows/ci.yml').readAsStringSync();
    });

    test('release.yml is gone; ci.yml validates main once', () {
      expect(File('.github/workflows/release.yml').existsSync(), isFalse);
      expect(release, isNot(contains('workflow_call')));
      expect(release, isNot(contains('uses: ./.github/workflows/ci.yml')));
    });

    test('a push to main never queues behind the previous merge\'s run', () {
      // Each push to main is its own CI group (its sha), so one merge's
      // smoke or production deploy never holds the next merge's release, and
      // a third merge never cancels a pending one. Pull requests still cancel
      // superseded runs. Release and preview keep their own job groups.
      expect(
        release,
        contains(
          r'group: ci-${{ github.event.pull_request.number || github.sha }}',
        ),
      );
      expect(
        release,
        contains(
          r"cancel-in-progress: ${{ github.event_name == 'pull_request' }}",
        ),
      );
      expect(release, isNot(contains(r'|| github.ref }}')));
    });

    test('Semantic Release runs after the analyze job, on push to main only', () {
      final start = release.indexOf('\n  release:\n');
      final end = release.indexOf('\n  production:\n');
      expect(start, greaterThan(-1));
      expect(end, greaterThan(start));
      final job = release.substring(start, end);
      expect(job, contains('name: Semantic Release'));
      expect(job, contains('needs: test\n'));
      expect(
        job,
        contains(
          "if: github.event_name == 'push' && github.ref == 'refs/heads/main'",
        ),
      );
      expect(job, contains('group: release'));
      expect(job, contains('cancel-in-progress: false'));
      expect(job, contains('contents: write'));
      expect(job, contains(r'ssh-key: ${{ secrets.RELEASE_DEPLOY_KEY }}'));
      expect(job, contains('npx semantic-release'));
      // Web smoke is advisory and never holds a release.
      expect(job, isNot(contains('needs: preview')));
      expect(job, isNot(contains('smoke')));
    });

    test('release calls Deploy web only after this run tags a version', () {
      final job = release.indexOf('name: Production deploy');
      expect(job, greaterThan(-1));
      final section = release.substring(job);
      expect(section, contains("needs.release.outputs.released == 'true'"));
      expect(section, contains("vars.PRODUCTION_DEPLOY == 'true'"));
      expect(section, contains('uses: ./.github/workflows/deploy-web.yml'));
      expect(section, contains(r'tag: v${{ needs.release.outputs.version }}'));
      for (final name in [
        'CLOUDFLARE_API_TOKEN',
        'CF_ACCESS_CLIENT_ID',
        'CF_ACCESS_CLIENT_SECRET',
      ]) {
        expect(section, contains('$name: \${{ secrets.$name }}'), reason: name);
      }
      expect(section, isNot(contains('secrets: inherit')));
      expect(release, contains('tool/new_release_tag.sh'));
      expect(release, contains(r's#\^{}##'));
      expect(release, isNot(contains('vercel')));
      expect(release, isNot(contains('VERCEL')));
    });

    test('Deploy web runs from a release or by hand with a tag', () {
      expect(deploy, contains('workflow_call:'));
      expect(deploy, contains('workflow_dispatch:'));
      expect(
        RegExp(
          r'tag:\s*\n(\s+\w+:.*\n)*?\s+required: true',
        ).allMatches(deploy).length,
        2,
      );
      expect(deploy, contains('group: deploy-web'));
      expect(deploy, contains('cancel-in-progress: false'));
      expect(deploy, contains('contents: read'));
      expect(deploy, isNot(contains('contents: write')));
      expect(
        deploy,
        contains(r'^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'),
      );
    });

    test('builds the tag with its version and stamps version.json', () {
      expect(deploy, contains(r'ref: refs/tags/${{ inputs.tag }}'));
      expect(deploy, contains('persist-credentials: false'));
      expect(deploy, contains('subosito/flutter-action@v2.23.0'));
      expect(deploy, contains('--build-name="\$WEB_BUILD_VERSION"'));
      expect(deploy, contains('--build-number=0'));
      expect(deploy, contains('tool/write_web_build_sha.sh'));
      expect(deploy, contains('actions/setup-node@v7'));
      expect(deploy, isNot(contains('actions/setup-node@v4')));
    });

    test('refuses to deploy from any ref but main', () {
      // github.sha is the dispatch ref, and the Worker config comes from it.
      expect(deploy, contains("github.ref != 'refs/heads/main'"));
      final check = deploy.indexOf("github.ref != 'refs/heads/main'");
      final firstCheckout = deploy.indexOf('actions/checkout@v7');
      expect(check, greaterThan(-1));
      expect(firstCheckout, greaterThan(check));
    });

    test('takes the Worker config from this run, not from the old tag', () {
      // A rollback to a tag cut before KIN-155 (no wrangler.jsonc) or before
      // previews went on must still deploy with today's config.
      expect(deploy, contains(r'ref: ${{ github.sha }}'));
      expect(deploy, contains('path: deploy-config'));
      expect(
        deploy,
        contains('cp deploy-config/wrangler.jsonc wrangler.jsonc'),
      );
      expect(deploy, contains('cp deploy-config/web/_headers web/_headers'));
      final copyAt = deploy.indexOf('cp deploy-config/web/_headers');
      final buildAt = deploy.indexOf('flutter build web --release');
      expect(copyAt, greaterThan(-1));
      expect(buildAt, greaterThan(copyAt));
    });

    test('deploys with pinned Wrangler only when Cloudflare is configured', () {
      expect(
        deploy,
        contains(
          'npx --yes wrangler@4.173.1 deploy --tag "\$RELEASE_TAG" --message "Kaiomen web \$RELEASE_TAG"',
        ),
      );
      expect(deploy, contains("steps.cloudflare.outputs.configured == 'true'"));
      expect(deploy, contains('::notice::'));
      expect(deploy, contains(r'vars.CLOUDFLARE_ACCOUNT_ID'));
      expect(deploy, contains("WRANGLER_SEND_METRICS: 'false'"));
      expect(deploy, isNot(contains('wrangler preview')));
      expect(deploy, isNot(contains('continue-on-error')));
      expect(deploy, isNot(contains('set -x')));
    });

    test('confirms production serves this build through Access', () {
      final deployAt = deploy.indexOf('wrangler@4.173.1 deploy');
      final confirm = deploy.indexOf(
        'name: Confirm production serves this release',
      );
      expect(confirm, greaterThan(deployAt));
      final section = deploy.substring(confirm);
      expect(section, contains('PRODUCTION_URL'));
      expect(section, contains('/version.json'));
      expect(section, contains(r'CF-Access-Client-Id: $CF_ACCESS_CLIENT_ID'));
      expect(
        section,
        contains(r'CF-Access-Client-Secret: $CF_ACCESS_CLIENT_SECRET'),
      );
      expect(section, contains('git rev-parse HEAD'));
      expect(section, contains('.sha'));
      // KIN-156: production is kaiomen.informedcrew.com.
      expect(
        deploy,
        contains('PRODUCTION_URL: https://kaiomen.informedcrew.com'),
      );
      expect(deploy, isNot(contains('PRODUCTION_URL: https://kaiomen-web')));
      expect(deploy, isNot(contains('kindling.informedcrew.com')));
      for (final line in deploy.split('\n')) {
        if (line.contains('echo')) {
          expect(line, isNot(contains(r'$CF_ACCESS_CLIENT')), reason: line);
          expect(line, isNot(contains(r'$CLOUDFLARE_API_TOKEN')), reason: line);
        }
      }
    });

    test('preview and ci stay preview-only', () {
      for (final text in [preview, ci]) {
        expect(text, isNot(contains('wrangler deploy')));
        expect(text, isNot(contains('wrangler@4.173.1 deploy')));
        expect(text, isNot(contains('--prod')));
      }
    });
  });
}

File _list(Directory dir, String name, List<String> tags) {
  final file = File('${dir.path}/$name');
  final sorted = [...tags]..sort();
  file.writeAsStringSync('${sorted.join('\n')}\n');
  return file;
}
