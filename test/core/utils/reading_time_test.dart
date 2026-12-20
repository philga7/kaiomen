import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/utils/reading_time.dart';

void main() {
  test('rounds up to whole minutes at 200 words a minute', () {
    final words = List.filled(201, 'word').join(' ');
    expect(readingMinutes([words]), 2);
  });

  test('never says less than one minute', () {
    expect(readingMinutes(const []), 1);
    expect(readingMinutes(const ['In the beginning']), 1);
  });

  test('counts words across every verse', () {
    final verse = List.filled(100, 'word').join(' ');
    expect(readingMinutes([verse, verse, verse]), 2);
  });
}
