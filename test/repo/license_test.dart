import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('license and copyright notices (KIN-203)', () {
    test('LICENSE is the Sandiebeach LLC proprietary license', () {
      final license = File('LICENSE').readAsStringSync();
      expect(
        license,
        startsWith(
          'Proprietary License\n\n'
          'Copyright (c) 2026 Sandiebeach LLC. All Rights Reserved.\n',
        ),
      );
      const sections = [
        '1. OWNERSHIP',
        '2. RESTRICTIONS',
        '3. VIEWING ONLY',
        '4. NO WARRANTY',
        '5. TERMINATION',
        '6. LICENSING INQUIRIES',
        '7. GOVERNING LAW',
        'ACKNOWLEDGMENT',
      ];
      for (final section in sections) {
        expect(license, contains('\n$section\n'), reason: section);
      }
      expect(license, contains('of the State of Georgia'));
    });

    test('COPYRIGHT.md covers Kaiomen and points at the other notices', () {
      final copyright = File('COPYRIGHT.md').readAsStringSync();
      expect(
        copyright,
        contains('Copyright © 2026 Sandiebeach LLC. All Rights Reserved.'),
      );
      expect(copyright, contains('Last Updated: December 2026'));
      expect(copyright, contains('Kaiomen'));
      for (final path in [
        'LICENSE',
        'THIRD_PARTY.md',
        'pubspec.yaml',
        'package.json',
      ]) {
        expect(copyright, contains(']($path)'), reason: path);
      }
    });

    test('COPYRIGHT.md does not claim the public-domain Bible text', () {
      final copyright = File('COPYRIGHT.md').readAsStringSync();
      expect(copyright, contains('World English Bible'));
      expect(copyright, contains('public domain'));
    });

    test('README links the license and copyright notice', () {
      final readme = File('README.md').readAsStringSync();
      expect(readme, contains('© 2026 Sandiebeach LLC'));
      expect(readme, contains('](LICENSE)'));
      expect(readme, contains('](COPYRIGHT.md)'));
    });

    test('package.json is private and UNLICENSED', () {
      final package =
          jsonDecode(File('package.json').readAsStringSync())
              as Map<String, dynamic>;
      expect(package['license'], 'UNLICENSED');
      expect(package['private'], isTrue);
    });
  });
}
