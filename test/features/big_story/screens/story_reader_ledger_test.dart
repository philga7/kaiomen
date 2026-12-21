import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/core/widgets/ledger/hairline_progress.dart';
import 'package:kindling/core/widgets/ledger/label_chip.dart';
import 'package:kindling/core/widgets/ledger/now_box.dart';
import 'package:kindling/features/big_story/data/sample_story.dart';
import 'package:kindling/features/big_story/screens/story_reader_screen.dart';
import 'package:kindling/shared/widgets/passage_text.dart';
import 'package:kindling/shared/widgets/reader_chrome.dart';

import '../../../support/in_memory_local_store.dart';

Future<void> _pump(
  WidgetTester tester,
  ThemeData theme, {
  InMemoryLocalStore? store,
  Size size = const Size(390, 844),
}) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/story/1',
    routes: [
      GoRoute(path: '/story/:id', builder: (_, _) => const StoryReaderScreen()),
      GoRoute(path: '/home', builder: (_, _) => const Text('home')),
      GoRoute(path: '/quiz/:id', builder: (_, _) => const Text('quiz')),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localStoreServiceProvider.overrideWithValue(
          store ?? InMemoryLocalStore(),
        ),
      ],
      child: MaterialApp.router(theme: theme, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  for (final (name, theme) in [
    ('light', () => AppTheme.light),
    ('dark', () => AppTheme.dark),
  ]) {
    testWidgets('$name: Ledger header, meta, NOW box and hairline footer '
        '(KIN-171)', (tester) async {
      await _pump(tester, theme());

      expect(find.byType(ReaderHeader), findsOneWidget);
      expect(find.text('THE BIG STORY'), findsOneWidget);
      final title = tester.widget<Text>(find.text(sampleStory.title));
      expect(title.style?.fontFamily, contains('Lora'));
      expect(find.widgetWithText(LabelChip, AppStrings.webChip), findsOne);

      expect(
        find.textContaining(RegExp(r'^5 VERSES · ~1 MIN · STORY 1 OF 1')),
        findsOneWidget,
      );

      // The orientation text from the story's content, in a NOW box.
      expect(sampleStory.orientation, isNotEmpty);
      final now = tester.widget<NowBox>(find.byType(NowBox));
      expect(now.text, sampleStory.orientation);

      // Lora scripture through the shared passage widget.
      expect(find.byType(PassageText), findsWidgets);

      // The old quote card with its left accent is gone.
      expect(find.textContaining('quiet moments'), findsNothing);

      expect(find.text(AppStrings.storyProgress), findsOneWidget);
      expect(find.text(AppStrings.chapterProgress), findsNothing);
      expect(find.textContaining(RegExp(r'^verse \d of 5 · \d+%$')), findsOne);
      expect(find.byType(HairlineProgress), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
    });
  }

  testWidgets('the Continue button is a full-width primary at the end', (
    tester,
  ) async {
    await _pump(tester, AppTheme.light);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();

    final button = find.byType(ReaderPrimaryButton);
    expect(button, findsOneWidget);
    expect(
      tester.getRect(button).width,
      closeTo(tester.getRect(find.byType(ListView)).width - 48, 0.5),
    );
    expect(find.text('verse 5 of 5 · 100%'), findsOneWidget);
  });

  double continueOpacity(WidgetTester tester) => tester
      .widget<AnimatedOpacity>(
        find.ancestor(
          of: find.byType(ReaderPrimaryButton, skipOffstage: false),
          matching: find.byType(AnimatedOpacity, skipOffstage: false),
        ),
      )
      .opacity;

  testWidgets('a story that fits on screen can be finished without scrolling', (
    tester,
  ) async {
    await _pump(tester, AppTheme.light, size: const Size(1440, 900));

    expect(continueOpacity(tester), 1);
    expect(find.text('verse 5 of 5 · 100%'), findsOneWidget);

    await tester.tap(find.byType(ReaderPrimaryButton));
    await tester.pumpAndSettle();
    expect(find.text('quiz'), findsOneWidget);
  });

  testWidgets('Continue shows once a resize makes the story fit', (
    tester,
  ) async {
    // Short enough to scroll, tall enough that the list builds the button.
    await _pump(tester, AppTheme.light, size: const Size(1440, 480));
    expect(continueOpacity(tester), 0);

    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpAndSettle();
    expect(continueOpacity(tester), 1);
  });

  testWidgets('on a phone, Continue stays hidden and ignores taps before 80%', (
    tester,
  ) async {
    await _pump(tester, AppTheme.light);
    expect(find.textContaining('verse 1 of 5 · 0%'), findsOneWidget);

    final position = tester
        .widget<ListView>(find.byType(ListView))
        .controller!
        .position;
    position.jumpTo(position.maxScrollExtent * 0.7);
    await tester.pumpAndSettle();
    expect(continueOpacity(tester), 0);
    await tester.tap(
      find.byType(ReaderPrimaryButton, skipOffstage: false),
      warnIfMissed: false,
    );
    await tester.pumpAndSettle();
    expect(find.text('quiz'), findsNothing);

    position.jumpTo(position.maxScrollExtent);
    await tester.pumpAndSettle();
    expect(continueOpacity(tester), 1);
  });

  testWidgets('back from a deep-linked story lands on home', (tester) async {
    await _pump(tester, AppTheme.light);
    await tester.tap(find.byTooltip(AppStrings.backTooltip));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('a double tap on Continue records the story and opens the '
      'quiz once', (tester) async {
    final store = InMemoryLocalStore();
    await _pump(tester, AppTheme.light, store: store);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pumpAndSettle();

    final button = find.byType(ReaderPrimaryButton);
    await tester.tap(button);
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(find.text('quiz'), findsOneWidget);
    expect(store.ledger, hasLength(1));

    // One quiz page: a single back returns to the story.
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    nav.pop();
    await tester.pumpAndSettle();
    expect(find.byType(StoryReaderScreen), findsOneWidget);
  });
}
