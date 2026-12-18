import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// KIN-155: Kaiomen web is an assets-only Cloudflare Worker. These pins keep it
// free to run (no Worker script, so every request is a static-asset request)
// and keep the Flutter shell routing and cache policy that vercel.json had.
void main() {
  group('wrangler.jsonc', () {
    late Map<String, dynamic> config;

    setUpAll(() {
      config = _readJsonc('wrangler.jsonc');
    });

    test('is the assets-only kaiomen-web Worker serving build/web', () {
      expect(config['name'], 'kaiomen-web');
      expect(config['compatibility_date'], matches(r'^\d{4}-\d{2}-\d{2}$'));
      final assets = config['assets'] as Map<String, dynamic>;
      expect(assets['directory'], './build/web');
      expect(assets['not_found_handling'], 'single-page-application');
      // A script, a binding, or run_worker_first would make requests billable.
      expect(config.containsKey('main'), isFalse);
      expect(assets.containsKey('binding'), isFalse);
      expect(assets.containsKey('run_worker_first'), isFalse);
    });

    test('has an empty previews block, which wrangler preview requires', () {
      // Previews take the top-level assets and compatibility settings. The
      // Worker has no bindings or vars, so nothing differs for Previews.
      expect(config['previews'], <String, dynamic>{});
    });

    test('leaves the kaiomen.informedcrew.com Custom Domain to the Worker', () {
      // KIN-156: with a Custom Domain in `routes`, wrangler deploy rewrites the
      // domain records every time, which needs Workers Routes permission on the
      // token. The domain lives on the Worker instead (DEPLOY.md).
      expect(config.containsKey('route'), isFalse);
      expect(config.containsKey('routes'), isFalse);
      expect(
        File('wrangler.jsonc').readAsStringSync(),
        isNot(contains('kindling.informedcrew.com')),
      );
    });

    test('workers.dev and preview URLs are set explicitly and together', () {
      // Both stay false until Cloudflare Access protects the Worker
      // (DEPLOY.md, "Access before any address"). Never one without the other.
      expect(config['workers_dev'], isA<bool>());
      expect(config['preview_urls'], isA<bool>());
      expect(config['workers_dev'], config['preview_urls']);
    });

    test('Vercel config is gone', () {
      expect(File('vercel.json').existsSync(), isFalse);
    });
  });

  group('web/_headers', () {
    late String headers;

    setUpAll(() {
      headers = File('web/_headers').readAsStringSync();
    });

    test('sends informed-news security headers and noindex on every path', () {
      // Phil, 2026-12-18 (KIN-155). noindex stays until production is public.
      final all = _rules(headers)['/*']!;
      expect(all, containsPair('X-Content-Type-Options', 'nosniff'));
      expect(all, containsPair('X-Frame-Options', 'DENY'));
      expect(
        all,
        containsPair('Content-Security-Policy', "frame-ancestors 'none'"),
      );
      expect(
        all,
        containsPair('Referrer-Policy', 'strict-origin-when-cross-origin'),
      );
      expect(
        all,
        containsPair('Strict-Transport-Security', 'max-age=31536000'),
      );
      expect(all, containsPair('X-Robots-Tag', 'noindex'));
    });

    test('every file revalidates, as vercel.json effectively did', () {
      // vercel.json made content-hashed files immutable, but Flutter's web
      // output has no content-hashed file names, so nothing matched that rule.
      final rules = _rules(headers);
      expect(rules.keys, contains('/*'));
      expect(rules['/*'], containsPair('Cache-Control', 'no-cache'));
      for (final rule in rules.values) {
        expect(rule['Cache-Control'] ?? '', isNot(contains('immutable')));
        expect(rule.containsKey('Access-Control-Allow-Origin'), isFalse);
      }
    });
  });
}

Map<String, dynamic> _readJsonc(String path) {
  final lines = File(
    path,
  ).readAsLinesSync().where((line) => !line.trimLeft().startsWith('//'));
  return jsonDecode(lines.join('\n')) as Map<String, dynamic>;
}

/// Parses the `_headers` format: an unindented path line, then indented
/// `Name: value` lines. Comment lines start with `#`.
Map<String, Map<String, String>> _rules(String text) {
  final rules = <String, Map<String, String>>{};
  String? current;
  for (final line in text.split('\n')) {
    if (line.trim().isEmpty || line.trimLeft().startsWith('#')) continue;
    if (!line.startsWith(' ') && !line.startsWith('\t')) {
      current = line.trim();
      rules[current] = {};
      continue;
    }
    final colon = line.indexOf(':');
    expect(current, isNotNull, reason: line);
    rules[current]![line.substring(0, colon).trim()] = line
        .substring(colon + 1)
        .trim();
  }
  return rules;
}
