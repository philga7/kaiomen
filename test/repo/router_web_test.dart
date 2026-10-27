import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('KIN-80 path URLs', () {
    final main = File('lib/main.dart').readAsStringSync();
    final runApp = main.indexOf('runApp(');

    test('main.dart switches to path URLs before runApp', () {
      expect(
        main,
        contains("import 'package:flutter_web_plugins/url_strategy.dart';"),
      );
      final call = main.indexOf('usePathUrlStrategy();');
      expect(call, isNonNegative);
      expect(call, lessThan(runApp));
    });

    test('main.dart makes pushed routes reflect in the URL before runApp', () {
      final flag = main.indexOf(
        'GoRouter.optionURLReflectsImperativeAPIs = true;',
      );
      expect(flag, isNonNegative);
      expect(flag, lessThan(runApp));
    });

    test('pubspec depends on flutter_web_plugins from the SDK', () {
      expect(
        File('pubspec.yaml').readAsStringSync(),
        matches(RegExp(r'flutter_web_plugins:\s*\n\s+sdk: flutter')),
      );
    });
  });
}
