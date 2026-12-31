import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/core/constants/app_strings.dart';

/// [html] as a browser would show it: entities read, line breaks as spaces.
String _text(String html) => html
    .replaceAll(RegExp(r'\s+'), ' ')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&amp;', '&')
    .trim();

/// `web/privacy.html` is the privacy page for anything that can't read the
/// app's canvas, such as Google's check of the app's name (KIN-196).
void main() {
  final page = File('web/privacy.html');
  final shell = File('web/index.html');

  test('privacy.html has the app\'s privacy page, word for word', () {
    final html = page.readAsStringSync();

    expect(
      _text(
        RegExp(r'<h1>(.*?)</h1>', dotAll: true).firstMatch(html)!.group(1)!,
      ),
      AppStrings.privacyTitle,
    );
    final paragraphs = [
      for (final match in RegExp(
        r'<p>\s*<strong>(.*?)</strong>(.*?)</p>',
        dotAll: true,
      ).allMatches(html))
        '${_text(match.group(1)!)} ${_text(match.group(2)!)}',
    ];
    expect(paragraphs, [
      for (final section in AppStrings.privacySections)
        '${section.lead}${section.body}',
    ]);
    // So no other paragraph can say something the app doesn't.
    expect(RegExp('<p[ >]').allMatches(html), hasLength(paragraphs.length));
  });

  test(
    'privacy.html needs nothing else to load, and leads back to the app',
    () {
      final html = page.readAsStringSync();

      expect(html, contains('<title>Your privacy - Kaiomen</title>'));
      expect(html, isNot(contains('<script')));
      expect(html, contains('<a href="/">Kaiomen</a>'));
    },
  );

  test('the web shell links to it outside the canvas', () {
    final html = shell.readAsStringSync();

    expect(html, contains('<link rel="privacy-policy" href="privacy.html">'));
    expect(
      html,
      matches(
        RegExp(
          r'<noscript>.*<a href="privacy\.html">Your privacy</a>.*</noscript>',
          dotAll: true,
        ),
      ),
    );
  });
}
