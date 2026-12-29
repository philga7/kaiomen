import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/widgets/ledger/label_chip.dart';
import 'package:kindling/shared/widgets/reader_chrome.dart';

import '../../support/file_asset_bundle.dart';

const _longTitle = 'Who Do You Say I Am?';
const _shortTitle = 'Mark 4';

List<String> _storyTitles() => [
  for (final file in Directory(
    'assets/content/big_story',
  ).listSync().whereType<File>())
    if (RegExp(r'\d+\.json$').hasMatch(file.path))
      (jsonDecode(file.readAsStringSync()) as Map)['title'] as String,
];

/// Each book's last chapter, the longest title it can have.
List<String> _chapterTitles() {
  final index =
      jsonDecode(
            File(
              'assets/content/discipline/web_bible_index.json',
            ).readAsStringSync(),
          )
          as Map;
  return [
    for (final book in (index['books'] as List).cast<Map>())
      '${book['name']} ${book['chapterCount']}',
  ];
}

Future<void> _pump(
  WidgetTester tester,
  String title, {
  ThemeData? theme,
  double width = 320,
  double textScale = 1,
  bool withAction = false,
}) async {
  tester.view
    ..devicePixelRatio = 1
    // Taller than a phone: the test font is about twice as wide as Lora, so
    // double-size text takes many more lines here than in the app.
    ..physicalSize = Size(width, 1600);
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      home: Align(
        alignment: Alignment.topCenter,
        child: ReaderHeader(
          kicker: AppStrings.bigStoryLabel,
          title: title,
          onBack: () {},
          actions: [
            if (withAction)
              IconButton(
                tooltip: AppStrings.settingsTooltip,
                icon: const Icon(Icons.settings, size: 20),
                onPressed: () {},
              ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void _expectFullTitle(WidgetTester tester, String title) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(title));
  expect(paragraph.didExceedMaxLines, isFalse, reason: '"$title" is cut off');
  expect(tester.takeException(), isNull, reason: '"$title" overflows');
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('a long title shows in full at 320 (KIN-206)', (tester) async {
    await _pump(tester, _longTitle);
    _expectFullTitle(tester, _longTitle);
  });

  testWidgets('a long title shows in full at 320 with double-size text '
      '(KIN-206)', (tester) async {
    await _pump(tester, _longTitle, textScale: 2, withAction: true);
    _expectFullTitle(tester, _longTitle);
  });

  for (final (name, theme) in [
    ('light', () => AppTheme.light),
    ('dark', () => AppTheme.dark),
  ]) {
    for (final width in [320.0, 390.0, 1440.0]) {
      testWidgets('$name: every story and book title shows in full at '
          '${width.toInt()} (KIN-206)', (tester) async {
        final stories = _storyTitles();
        final chapters = _chapterTitles();
        expect(stories, contains(_longTitle));
        expect(stories, hasLength(liveStoryCount));
        expect(chapters, hasLength(66));

        for (final title in stories) {
          await _pump(tester, title, theme: theme(), width: width);
          _expectFullTitle(tester, title);
        }
        for (final title in chapters) {
          await _pump(
            tester,
            title,
            theme: theme(),
            width: width,
            withAction: true,
          );
          _expectFullTitle(tester, title);
        }
      });
    }
  }

  testWidgets('a wrapped title leaves the back button, kicker, chip and '
      'actions where they were (KIN-206)', (tester) async {
    List<Rect> rects() => [
      tester.getRect(find.byTooltip(AppStrings.backTooltip)),
      tester.getRect(find.text(AppStrings.bigStoryLabel.toUpperCase())),
      tester.getRect(find.byType(LabelChip)),
      tester.getRect(find.byTooltip(AppStrings.settingsTooltip)),
    ];

    await _pump(tester, _shortTitle, withAction: true);
    final short = rects();
    final shortHeight = tester.getSize(find.byType(ReaderHeader)).height;

    await _pump(tester, _longTitle, withAction: true);
    expect(rects(), short);
    expect(
      tester.getSize(find.byType(ReaderHeader)).height,
      greaterThan(shortHeight),
    );
  });

  testWidgets('a short title keeps the one-line header (KIN-206)', (
    tester,
  ) async {
    await _pump(tester, _shortTitle, withAction: true);

    final header = tester.getRect(find.byType(ReaderHeader));
    expect(header.height, 64);
    // Back button, chip and settings share one center line.
    for (final finder in [
      find.byTooltip(AppStrings.backTooltip),
      find.byType(LabelChip),
      find.byTooltip(AppStrings.settingsTooltip),
    ]) {
      expect(tester.getCenter(finder).dy, header.center.dy);
    }
  });
}
