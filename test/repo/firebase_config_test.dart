import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('firebase.json', () {
    Map<String, dynamic> readConfig() =>
        jsonDecode(File('firebase.json').readAsStringSync())
            as Map<String, dynamic>;

    test('registers the web app alongside android and ios', () {
      final config = readConfig();
      final configurations =
          config['flutter']['platforms']['dart']['lib/firebase_options.dart']['configurations']
              as Map;
      expect(configurations['web'], '1:8133713019:web:f0c6302cec2e375b3616de');
      expect(configurations, contains('android'));
      expect(configurations, contains('ios'));
    });

    test('has no Firebase Hosting config (Cloudflare hosts the web app)', () {
      expect(readConfig(), isNot(contains('hosting')));
    });

    test('firebase_options.dart is configured for web', () {
      final source = File('lib/firebase_options.dart').readAsStringSync();
      expect(source, isNot(contains('have not been configured for web')));
    });
  });

  group('docs', () {
    String read(String path) => File(path).readAsStringSync();

    test('README no longer says the web app does not boot', () {
      expect(read('README.md'), isNot(contains('does not boot yet')));
    });

    test('ROADMAP still records KIN-56 and KIN-57 as Done foundation', () {
      final roadmap = read('docs/ROADMAP.md');
      // Current-next table is trimmed; Done status lives in Sequence notes.
      expect(roadmap, contains('KIN-56/57'));
      expect(roadmap, contains('Console + auth providers Done (KIN-56/57)'));
    });

    test('DECISIONS no longer says Firebase web options are missing', () {
      expect(
        read('docs/DECISIONS.md'),
        isNot(contains('Firebase web options are still missing')),
      );
    });
  });
}
