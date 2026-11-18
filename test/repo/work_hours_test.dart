import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('work hours rule', () {
    test('AGENTS.md has a Work hours section before Agent responsibilities', () {
      final agents = File('AGENTS.md').readAsStringSync();
      final start = agents.indexOf('\n## Work hours\n');
      expect(start, greaterThanOrEqualTo(0));
      expect(start, lessThan(agents.indexOf('\n## Agent responsibilities\n')));
    });

    test('the Work hours section names the zone and both times', () {
      final agents = File('AGENTS.md').readAsStringSync();
      final start = agents.indexOf('\n## Work hours\n');
      expect(start, greaterThanOrEqualTo(0));
      final next = agents.indexOf('\n## ', start + 1);
      final section = agents.substring(start, next < 0 ? agents.length : next);
      expect(section, contains('America/New_York'));
      expect(section, contains('9:00'));
      expect(section, contains('6:00'));
    });

    test('CLAUDE.md states the window and points to AGENTS.md', () {
      final claude = File('CLAUDE.md').readAsStringSync();
      expect(claude, contains('America/New_York'));
      expect(claude, contains('9:00'));
      expect(claude, contains('6:00'));
      expect(claude, contains('AGENTS.md'));
      expect(claude, contains('## Work hours'));
      expect(
        'First check the time in America/New_York'.allMatches(claude).length,
        2,
      );
    });
  });
}
