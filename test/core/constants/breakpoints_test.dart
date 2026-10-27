import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/constants/breakpoints.dart';

void main() {
  group('Breakpoints.classify', () {
    test('widths below 600 are compact', () {
      expect(Breakpoints.classify(0), WindowSizeClass.compact);
      expect(Breakpoints.classify(390), WindowSizeClass.compact);
      expect(Breakpoints.classify(599), WindowSizeClass.compact);
    });

    test('widths 600 to 839 are medium', () {
      expect(Breakpoints.classify(600), WindowSizeClass.medium);
      expect(Breakpoints.classify(700), WindowSizeClass.medium);
      expect(Breakpoints.classify(839), WindowSizeClass.medium);
    });

    test('widths from 840 are expanded', () {
      expect(Breakpoints.classify(840), WindowSizeClass.expanded);
      expect(Breakpoints.classify(1440), WindowSizeClass.expanded);
      expect(Breakpoints.classify(2560), WindowSizeClass.expanded);
    });
  });

  test('content column is capped at 720', () {
    expect(Breakpoints.maxContentWidth, 720);
  });
}
