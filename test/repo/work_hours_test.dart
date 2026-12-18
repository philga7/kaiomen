import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('work hours rule', () {
    test(
      'AGENTS.md has a Work hours section before Agent responsibilities',
      () {
        final agents = File('AGENTS.md').readAsStringSync();
        final start = agents.indexOf('\n## Work hours\n');
        expect(start, greaterThanOrEqualTo(0));
        expect(
          start,
          lessThan(agents.indexOf('\n## Agent responsibilities\n')),
        );
      },
    );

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
      // Only the builder checks the clock; the review runs at any hour (KIN-160).
      expect(
        'First check the time in America/New_York'.allMatches(claude).length,
        1,
      );
    });

    test('the automatic PR review runs at any hour (KIN-160)', () {
      final claude = File('CLAUDE.md').readAsStringSync();
      final review = _section(claude, '## When reviewing a PR');
      final build = _section(claude, '## When building from an issue');
      expect(review, isNot(contains('First check the time')));
      expect(review, isNot(contains('stop without acting')));
      expect(review, contains('runs at any hour'));
      expect(build, contains('First check the time in America/New_York'));

      final agents = File('AGENTS.md').readAsStringSync();
      final hours = _section(agents, '## Work hours');
      expect(hours, contains('claude-review'));
      expect(hours, contains('runs at any hour'));
      expect(hours, contains('Merges happen only after 6:00pm ET'));
    });
  });
}

String _section(String text, String heading) {
  final start = text.indexOf('\n$heading\n');
  expect(start, greaterThanOrEqualTo(0), reason: heading);
  final next = text.indexOf('\n## ', start + 1);
  return text.substring(start, next < 0 ? text.length : next);
}
