import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// KIN-143: these Firebase packages were unused and bloated the web bundle.
// KIN-93 may re-add `firebase_analytics` when analytics events are wired;
// that change should remove it from this list.
const _droppedPackages = [
  'firebase_messaging',
  'firebase_remote_config',
  'firebase_analytics',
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
  });
}
