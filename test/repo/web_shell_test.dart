import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KIN-81 web shell', () {
    test('index.html brands Kaiomen with AppColors theme-color', () {
      final html = File('web/index.html').readAsStringSync();
      expect(html, contains('<title>Kaiomen</title>'));
      expect(
        html,
        contains(
          'name="description" content="Kaiomen — a gamified Bible reading app for curious, unchurched Gen Z."',
        ),
      );
      expect(html, contains('name="theme-color" content="#C17D3C"'));
      expect(html, contains('property="og:title" content="Kaiomen"'));
      expect(
        html,
        contains(
          'property="og:description" content="Kaiomen — a gamified Bible reading app for curious, unchurched Gen Z."',
        ),
      );
      expect(html, contains('property="og:type" content="website"'));
      expect(html, contains('name="twitter:card" content="summary"'));
      expect(html, contains('name="twitter:title" content="Kaiomen"'));
      expect(
        html,
        contains(
          'name="twitter:description" content="Kaiomen — a gamified Bible reading app for curious, unchurched Gen Z."',
        ),
      );
      expect(html, isNot(contains('og:image')));
      expect(html, isNot(contains('rel="canonical"')));
      expect(html, isNot(contains('vercel.app')));
      expect(html, isNot(contains('workers.dev')));
      expect(html, contains('kindling-boot'));
      expect(
        html,
        contains('name="apple-mobile-web-app-title" content="Kaiomen"'),
      );
      expect(html, contains('aria-label="Loading Kaiomen"'));
      expect(html, contains('<div class="brand">Kaiomen</div>'));
      expect(html, contains("'Kaiomen failed to load'"));
      expect(html, isNot(contains('Kindling')));
      expect(html, contains('apple-touch-icon'));
      expect(html, isNot(contains('A new Flutter project.')));
      expect(html, isNot(contains('#0175C2')));
    });

    test('KIN-166: manifest link sends credentials behind Access', () {
      // Without credentials, Cloudflare Access answers the manifest fetch
      // with a redirect to its login page and the console logs CORS errors.
      final html = File('web/index.html').readAsStringSync();
      final links = RegExp(
        r'<link[^>]*rel="manifest"[^>]*>',
      ).allMatches(html).map((m) => m.group(0)!).toList();
      expect(links, hasLength(1));
      expect(links.single, contains('href="manifest.json"'));
      expect(links.single, contains('crossorigin="use-credentials"'));
    });

    test('manifest.json has Kaiomen install metadata', () {
      final manifest =
          jsonDecode(File('web/manifest.json').readAsStringSync())
              as Map<String, dynamic>;
      expect(manifest['name'], 'Kaiomen');
      expect(manifest['short_name'], 'Kaiomen');
      expect(manifest['display'], 'standalone');
      expect(manifest['start_url'], '.');
      expect(manifest['theme_color'], '#C17D3C');
      expect(manifest['background_color'], '#F7F6F2');
      expect(
        manifest['description'],
        'Kaiomen — a gamified Bible reading app for curious, unchurched Gen Z.',
      );
      final icons = manifest['icons'] as List<dynamic>;
      expect(icons.length, greaterThanOrEqualTo(4));
      expect(icons.any((i) => (i as Map)['purpose'] == 'maskable'), isTrue);
    });

    test('final brand source exists and interim mark is retired', () {
      expect(File('assets/brand/kindling-icon.svg').existsSync(), isTrue);
      expect(File('assets/brand/kindling-icon-1024.png').existsSync(), isTrue);
      expect(
        File('assets/brand/kindling-mark-interim.svg').existsSync(),
        isFalse,
      );
      expect(
        File('assets/brand/kindling-mark-interim-1024.png').existsSync(),
        isFalse,
      );
      for (final path in [
        'web/favicon.png',
        'web/icons/Icon-192.png',
        'web/icons/Icon-512.png',
        'web/icons/Icon-maskable-192.png',
        'web/icons/Icon-maskable-512.png',
        'web/icons/apple-touch-icon.png',
      ]) {
        expect(File(path).existsSync(), isTrue, reason: path);
      }
    });

    test('ROADMAP advances Current next past the guest-sample fixes', () {
      final roadmap = File('docs/ROADMAP.md').readAsStringSync();
      expect(roadmap, contains('**Next:** none in KIN-75'));
      expect(roadmap, contains('[KIN-95]'));
      expect(roadmap, contains('is **Done**'));
      expect(roadmap, contains('KIN-107'));
      expect(roadmap, contains('**In Review**'));
      expect(
        roadmap,
        contains(
          'Browser smoke tests (agent-browser or integration) — **Done**',
        ),
      );
      expect(roadmap, isNot(contains('browser smoke is in review')));
      expect(
        roadmap,
        contains(
          'Dark theme consistent across screens (or pin light until ready) — **Done**',
        ),
      );
      expect(roadmap, isNot(contains('(this PR)')));
      expect(
        roadmap,
        contains(
          'Faster Bible loading on web (split/lazy-load + cache) — **Done**',
        ),
      );
      expect(
        roadmap,
        contains(
          'Browser storage durability (persist + guest nudge) — **Done**',
        ),
      );
      expect(
        roadmap,
        contains(
          'Home Discipline card heading overflow at narrow widths — **Done**',
        ),
      );
      expect(
        roadmap,
        contains('Responsive app shell + breakpoints — **Done**'),
      );
      expect(
        roadmap,
        contains('Router: onboarding gate + browser URL/back — **Done**'),
      );
      expect(roadmap, isNot(contains('Router gap')));
      expect(roadmap, contains('Audit native-only plugins for web — **Done**'));
      expect(
        roadmap,
        contains('Brand web shell (index/manifest/icons) — **Done**'),
      );
    });
  });

  group('KIN-129 boot overlay dark mode', () {
    test('boot overlay is not light-only under prefers-color-scheme: dark', () {
      final html = File('web/index.html').readAsStringSync();
      final start = html.indexOf('@media (prefers-color-scheme: dark)');
      expect(start, isNonNegative, reason: 'missing dark media query');
      final end = html.indexOf('</style>', start);
      final dark = html.substring(start, end);
      expect(dark, contains('html, body'));
      expect(dark, contains('#kindling-boot'));
      // AppColors.parchmentDark
      expect(dark, contains('#171614'));
      // Dark overlay values stay as shipped in KIN-129.
      expect(dark, contains('background-color: #171614;'));
      expect(
        dark,
        contains(
          'radial-gradient(ellipse at 50% 35%, #252320 0%, #171614 55%, #1C1B19 100%)',
        ),
      );
      expect(dark, contains('color: #F7F6F2;'));
      expect(dark, contains('color: #D4956A;'));
      expect(dark, contains('color: #A39E96;'));
    });

    test('light defaults pin the exact boot overlay values', () {
      final html = File('web/index.html').readAsStringSync();
      final styleStart = html.indexOf('<style>');
      final darkStart = html.indexOf('@media (prefers-color-scheme: dark)');
      expect(styleStart, isNonNegative);
      expect(darkStart, greaterThan(styleStart));
      final light = html.substring(styleStart, darkStart);
      // AppColors.parchment page background.
      expect(light, contains('background-color: #F7F6F2;'));
      expect(
        light,
        contains(
          'background: radial-gradient(ellipse at 50% 35%, '
          '#F0EDE6 0%, #F7F6F2 55%, #EDE9E0 100%);',
        ),
      );
      // AppColors.textPrimary
      expect(light, contains('color: #1A1714;'));
      // Brand and hint text.
      expect(light, contains('color: #C17D3C;'));
      expect(light, contains('color: #6B6560;'));
    });

    test('index.html declares color-scheme light dark', () {
      final html = File('web/index.html').readAsStringSync();
      expect(html, contains('<meta name="color-scheme" content="light dark">'));
    });
  });

  group('KIN-48 icons', () {
    test('every manifest icon matches its declared size, type and purpose', () {
      final manifest =
          jsonDecode(File('web/manifest.json').readAsStringSync())
              as Map<String, dynamic>;
      final icons = (manifest['icons'] as List<dynamic>)
          .cast<Map<String, dynamic>>();
      expect(icons.length, 4);
      for (final icon in icons) {
        final src = icon['src'] as String;
        final file = File('web/$src');
        expect(file.existsSync(), isTrue, reason: src);
        final header = _readPngHeader(file);
        expect('${header.width}x${header.height}', icon['sizes'], reason: src);
        expect(icon['type'], 'image/png', reason: src);
        expect(icon['purpose'], anyOf('any', 'maskable'), reason: src);
      }
      final maskableSizes = icons
          .where((i) => i['purpose'] == 'maskable')
          .map((i) => i['sizes'])
          .toSet();
      expect(maskableSizes, containsAll(<String>['192x192', '512x512']));
    });

    test('generated PNGs are opaque RGB at their expected sizes', () {
      const expected = {
        'web/favicon.png': 48,
        'web/icons/apple-touch-icon.png': 180,
        'web/icons/Icon-192.png': 192,
        'web/icons/Icon-512.png': 512,
        'web/icons/Icon-maskable-192.png': 192,
        'web/icons/Icon-maskable-512.png': 512,
        'assets/brand/kindling-icon-1024.png': 1024,
        'assets/brand/kindling-icon-60-preview.png': 60,
      };
      expected.forEach((path, size) {
        final header = _readPngHeader(File(path));
        expect(header.colorType, 2, reason: '$path must be RGB, no alpha');
        expect(header.width, size, reason: path);
        expect(header.height, size, reason: path);
      });
    });

    test('index.html declares icon sizes and references existing files', () {
      final html = File('web/index.html').readAsStringSync();
      expect(
        html,
        contains(
          '<link rel="apple-touch-icon" sizes="180x180" '
          'href="icons/apple-touch-icon.png">',
        ),
      );
      expect(
        html,
        contains(
          '<link rel="icon" type="image/png" sizes="48x48" '
          'href="favicon.png"/>',
        ),
      );
      final refs = RegExp(
        r'(?:href|src)="([^"]+\.png)"',
      ).allMatches(html).map((m) => m.group(1)!).toList();
      expect(refs, isNotEmpty);
      for (final ref in refs) {
        expect(File('web/$ref').existsSync(), isTrue, reason: ref);
      }
    });
  });
}

({int width, int height, int colorType}) _readPngHeader(File file) {
  final bytes = file.readAsBytesSync();
  const signature = [137, 80, 78, 71, 13, 10, 26, 10];
  expect(bytes.length, greaterThan(25), reason: file.path);
  expect(bytes.sublist(0, 8), signature, reason: '${file.path} is not a PNG');
  final data = ByteData.sublistView(bytes);
  return (
    width: data.getUint32(16),
    height: data.getUint32(20),
    colorType: bytes[25],
  );
}
