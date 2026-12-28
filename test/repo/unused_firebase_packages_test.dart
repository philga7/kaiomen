import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// KIN-143: these Firebase packages were unused and bloated the web bundle.
// KIN-93 brought `firebase_analytics` back, behind one service file.
const _droppedPackages = [
  'firebase_messaging',
  'firebase_remote_config',
];

void main() {
  group('unused Firebase packages stay out of pubspec.yaml', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();

    for (final name in _droppedPackages) {
      test('$name is not a dependency', () {
        expect(
          RegExp('^\\s*$name\\s*:', multiLine: true).hasMatch(pubspec),
          isFalse,
        );
      });
    }

    test('firebase_core, firebase_auth, cloud_firestore remain', () {
      for (final name in ['firebase_core', 'firebase_auth', 'cloud_firestore']) {
        expect(RegExp('^\\s*$name\\s*:', multiLine: true).hasMatch(pubspec),
            isTrue,
            reason: name);
      }
    });

    for (final (package, service) in [
      ('firebase_analytics', 'analytics_service.dart'),
      ('cloud_firestore', 'progress_sync_service.dart'),
    ]) {
      test('only $service uses $package', () {
        final users = [
          for (final file in Directory('lib').listSync(recursive: true))
            if (file is File &&
                file.path.endsWith('.dart') &&
                file.readAsStringSync().contains('package:$package'))
              file.path.replaceAll(r'\', '/'),
        ];
        expect(users, ['lib/core/services/$service']);
      });
    }

    // The native SDK starts by itself at launch, before the gate in
    // analytics_service.dart can run.
    test('analytics stays off by default in native builds', () {
      expect(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
        matches(
          RegExp(
            r'android:name="firebase_analytics_collection_enabled"\s+'
            r'android:value="false"',
          ),
        ),
      );
      expect(
        File('ios/Runner/Info.plist').readAsStringSync(),
        matches(
          RegExp(
            r'<key>FIREBASE_ANALYTICS_COLLECTION_ENABLED</key>\s*<false/>',
          ),
        ),
      );
    });
  });
}
