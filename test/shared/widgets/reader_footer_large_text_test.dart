import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';
import 'package:kindling/shared/widgets/reader_chrome.dart';

import '../../support/file_asset_bundle.dart';
import '../../support/in_memory_local_store.dart';

// The test font is much wider than Geist Mono, so these widths are stricter
// than the app's.

void _setView(WidgetTester tester, Size size, double textScale) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Finder get _count => find.textContaining(RegExp(r'^verse \d+ of \d+'));

/// Every word of [label] sits on one line, and [label] stays clear of [count].
void _expectCleanLabel(WidgetTester tester, String label) {
  final labelFinder = find.text(label);
  final countFinder = _count;
  final paragraph = tester.renderObject<RenderParagraph>(labelFinder);
  for (final word in RegExp(r'\S+').allMatches(label)) {
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(baseOffset: word.start, extentOffset: word.end),
    );
    expect(
      {for (final box in boxes) box.top},
      hasLength(1),
      reason: '"${word[0]}" is split across lines',
    );
  }
  final labelRect = tester.getRect(labelFinder);
  final countRect = tester.getRect(countFinder);
  expect(labelRect.overlaps(countRect), isFalse, reason: 'label under count');
  final footer = tester.getRect(find.byType(ReaderProgressFooter));
  for (final rect in [labelRect, countRect]) {
    expect(rect.left, greaterThanOrEqualTo(footer.left));
    expect(rect.right, lessThanOrEqualTo(footer.right));
  }
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final width in [320.0, 390.0]) {
    for (final scale in [1.0, 1.3, 1.5, 2.0]) {
      testWidgets('footer label and count stay readable at ${width.toInt()} '
          'with ${scale}x text (KIN-207)', (tester) async {
        for (final label in [
          AppStrings.storyProgress,
          AppStrings.chapterProgress,
        ]) {
          _setView(tester, Size(width, 844), scale);
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                bottomNavigationBar: ReaderProgressFooter(
                  progress: 1,
                  verseCount: 176,
                  label: label,
                ),
              ),
            ),
          );
          _expectCleanLabel(tester, label);
        }
      });
    }
  }

  testWidgets('at normal text size the label and count share one line '
      '(KIN-207)', (tester) async {
    _setView(tester, const Size(390, 844), 1);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          bottomNavigationBar: ReaderProgressFooter(
            progress: 0,
            verseCount: 3,
            label: 'PROGRESS',
          ),
        ),
      ),
    );
    final label = tester.getRect(find.text('PROGRESS'));
    final count = tester.getRect(_count);
    final footer = tester.getRect(find.byType(ReaderProgressFooter));
    expect(label.center.dy, count.center.dy);
    expect(label.left, footer.left + 24);
    expect(count.right, footer.right - 24);
  });

  for (final width in [for (var w = 200.0; w <= 900; w += 20) w]) {
    testWidgets('the footer keeps its height all through a chapter at '
        '${width.toInt()} (KIN-207)', (tester) async {
      _setView(tester, Size(width, 844), 1);
      final heights = <double>{};
      for (final progress in [0.0, 0.05, 0.095, 0.3, 0.33, 0.5, 0.99, 1.0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              bottomNavigationBar: ReaderProgressFooter(
                progress: progress,
                verseCount: 31,
                label: AppStrings.chapterProgress,
              ),
            ),
          ),
        );
        heights.add(tester.getSize(find.byType(ReaderProgressFooter)).height);
      }
      expect(heights, hasLength(1));
    });
  }

  // The test font makes the chapter reader's header far taller than in the app
  // (394px of 568), so that case gets a taller screen.
  for (final (name, height, path, route, screen, label) in [
    (
      'story',
      568.0,
      '/story/1',
      '/story/:id',
      const StoryReaderScreen() as Widget,
      AppStrings.storyProgress,
    ),
    (
      'chapter',
      660.0,
      '/chapter/genesis/1',
      '/chapter/:book/:chapter',
      const ChapterReaderScreen(),
      AppStrings.chapterProgress,
    ),
  ]) {
    testWidgets('$name reader: the passage shows and scrolls at 320 wide with '
        'double-size text (KIN-207)', (tester) async {
      _setView(tester, Size(320, height), 2);
      final router = GoRouter(
        initialLocation: path,
        routes: [GoRoute(path: route, builder: (_, _) => screen)],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...bundledContentOverrides,
            localStoreServiceProvider.overrideWithValue(InMemoryLocalStore()),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectCleanLabel(tester, label);
      final passage = find.byType(Scrollable);
      expect(tester.getSize(passage).height, greaterThanOrEqualTo(64));
      final position = tester.state<ScrollableState>(passage).position;
      expect(position.maxScrollExtent, greaterThan(0));
      await tester.drag(passage, const Offset(0, -60));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(0));
    });
  }
}
