import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KIN-81 web shell', () {
    test('index.html brands Kindling with AppColors theme-color', () {
      final html = File('web/index.html').readAsStringSync();
      expect(html, contains('<title>Kindling</title>'));
      expect(html, contains('name="theme-color" content="#C17D3C"'));
      expect(html, contains('kindling-boot'));
      expect(html, contains('apple-touch-icon'));
      expect(html, isNot(contains('A new Flutter project.')));
      expect(html, isNot(contains('#0175C2')));
    });

    test('manifest.json has Kindling install metadata', () {
      final manifest = jsonDecode(File('web/manifest.json').readAsStringSync())
          as Map<String, dynamic>;
      expect(manifest['name'], 'Kindling');
      expect(manifest['short_name'], 'Kindling');
      expect(manifest['display'], 'standalone');
      expect(manifest['start_url'], '.');
      expect(manifest['theme_color'], '#C17D3C');
      expect(manifest['background_color'], '#F7F6F2');
      expect(manifest['description'], isNot(contains('A new Flutter project.')));
      final icons = manifest['icons'] as List<dynamic>;
      expect(icons.length, greaterThanOrEqualTo(4));
      expect(
        icons.any((i) => (i as Map)['purpose'] == 'maskable'),
        isTrue,
      );
    });

    test('interim brand source and web icons exist', () {
      expect(File('assets/brand/kindling-mark-interim.svg').existsSync(), isTrue);
      expect(
        File('assets/brand/kindling-mark-interim-1024.png').existsSync(),
        isTrue,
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

    test('ROADMAP advances Current next past KIN-78/81', () {
      final roadmap = File('docs/ROADMAP.md').readAsStringSync();
      expect(roadmap, contains('**Next:** KIN-13/14'));
      expect(roadmap, contains('| **1** | [KIN-13]'));
      expect(
        roadmap,
        contains('Audit native-only plugins for web — **Done on merge**'),
      );
      expect(
        roadmap,
        contains('Brand web shell (index/manifest/icons) — **Done on merge**'),
      );
    });
  });
}
