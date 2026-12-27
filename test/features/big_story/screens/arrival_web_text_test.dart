import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/shared/widgets/passage_text.dart';

/// Verse text of [chapter] in the bundled WEB book [slug], by verse number.
Map<int, String> _bundledChapter(String slug, int chapter) {
  final book =
      jsonDecode(
            File(
              'assets/content/discipline/books/$slug.json',
            ).readAsStringSync(),
          )
          as Map<String, dynamic>;
  final entry = (book['chapters'] as List)
      .cast<Map<String, dynamic>>()
      .singleWhere((c) => c['number'] == chapter);
  return {
    for (final verse in (entry['verses'] as List).cast<Map<String, dynamic>>())
      verse['number'] as int: verse['text'] as String,
  };
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('The Arrival shows Mark 1:1-5 exactly as bundled', (
    tester,
  ) async {
    // Tall enough for the lazy list to build every verse.
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      initialLocation: '/story/1',
      routes: [
        GoRoute(
          path: '/story/:id',
          builder: (_, _) => const StoryReaderScreen(),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(child: MaterialApp.router(routerConfig: router)),
    );
    await tester.pumpAndSettle();

    final shown = [
      for (final passage in tester.widgetList<PassageText>(
        find.byType(PassageText),
      ))
        (passage.verseNumber, passage.text),
    ];
    final mark1 = _bundledChapter('mark', 1);

    expect(shown, [for (var n = 1; n <= 5; n++) (n, mark1[n]!)]);
  });

  const quizQuotes = {
    'question 1': (
      AppStrings.quizQuestion1Explanation,
      AppStrings.quizQuestion1Reference,
    ),
    'question 2': (
      AppStrings.quizQuestion2Explanation,
      AppStrings.quizQuestion2Reference,
    ),
  };

  for (final MapEntry(key: name, value: (explanation, reference))
      in quizQuotes.entries) {
    test('the $name quote is in the bundled verse it cites', () {
      final quote = RegExp('"([^"]+)"').firstMatch(explanation)!.group(1)!;
      final cited = RegExp(r'^(\w+) (\d+):(\d+)$').firstMatch(reference)!;
      final text = _bundledChapter(
        cited[1]!.toLowerCase(),
        int.parse(cited[2]!),
      )[int.parse(cited[3]!)];

      expect(text, contains(quote), reason: reference);
    });
  }
}
