import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KIN-78 plugin web audit', () {
    test('pubspec.yaml does not depend on purchases_flutter', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, isNot(contains('purchases_flutter')));
    });

    test('DECISIONS documents purchases_flutter removal and plugin inventory', () {
      final decisions = File('docs/DECISIONS.md').readAsStringSync();
      expect(decisions.toLowerCase(), contains('purchases_flutter'));
      expect(
        decisions.contains('removed') ||
            decisions.contains('Removed') ||
            decisions.contains('RevenueCat'),
        isTrue,
      );
    });
  });
}
