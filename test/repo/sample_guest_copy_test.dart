import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib has no sample guest stats or a second story count', () {
    const forbidden = [
      'Alex S.',
      '2480',
      '2,480',
      '47 days',
      'Lvl 14',
      'First Spark',
      '7-Day Flame',
      'Story 10',
      'Perfect Quiz',
      'of 50',
      '/story/12',
    ];
    final hits = <String>[];
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      final source = entity.readAsStringSync();
      for (final needle in forbidden) {
        if (source.contains(needle)) hits.add('${entity.path}: $needle');
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });
}
