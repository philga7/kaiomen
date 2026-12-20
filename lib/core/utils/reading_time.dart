/// Approximate reading time for the reader meta line (KIN-171).
///
/// Counts words across [texts] at [wordsPerMinute], rounds up, and never
/// says less than one minute.
int readingMinutes(Iterable<String> texts, {int wordsPerMinute = 200}) {
  var words = 0;
  for (final text in texts) {
    words += text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
  }
  final minutes = (words / wordsPerMinute).ceil();
  return minutes < 1 ? 1 : minutes;
}
