import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('web hosting docs', () {
    test('VISION, ROADMAP and technical_spec name Vercel, not Firebase Hosting',
        () {
      const paths = [
        'docs/VISION.md',
        'docs/ROADMAP.md',
        'docs/technical_spec.md',
      ];
      for (final path in paths) {
        final text = File(path).readAsStringSync();
        expect(text, isNot(contains('Firebase Hosting')), reason: path);
        expect(text, contains('Vercel'), reason: path);
      }
    });

    test('DECISIONS records the Firebase backend + Vercel hosting decision',
        () {
      final decisions = File('docs/DECISIONS.md').readAsStringSync();
      const heading =
          '## 2026-10-22 — Firebase stays the backend; Vercel hosts the web app';
      expect(decisions, contains(heading));

      final start = decisions.indexOf(heading);
      final end = decisions.indexOf('\n---', start);
      final entry = decisions.substring(start, end);
      expect(entry, contains('browse/KIN-83'));
      expect(entry, contains('flutter build web --release'));
      expect(entry, contains('Vercel CLI'));
      expect(entry, contains('KIN-58'));
      expect(entry, contains('authorized domains'));
      expect(entry, contains('VPS'));
    });

    test('the Vercel hosting decision remains recorded', () {
      // Newer dated entries may sit above this one; the Vercel ship path
      // must stay findable (not that it is forever the top heading).
      final decisions = File('docs/DECISIONS.md').readAsStringSync();
      expect(
        decisions,
        contains(
          '## 2026-10-22 — Firebase stays the backend; Vercel hosts the web app',
        ),
      );
    });
  });
}
