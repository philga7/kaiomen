import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_colors.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/gamification/screens/profile_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';
import 'package:kindling/features/settings/screens/settings_screen.dart';
import 'package:kindling/shared/widgets/app_shell.dart';
import 'package:kindling/shared/widgets/passage_text.dart';

import '../../support/in_memory_local_store.dart';

bool _isLightFill(Color color) =>
    color == AppColors.parchment ||
    color == AppColors.surfaceLight ||
    color == AppColors.cardLight;

class _FakeBibleContentService implements BibleContentService {
  @override
  final int parsedBookCacheLimit = 3;

  @override
  Future<List<BibleBookSummary>> loadBooks() async => const [
    BibleBookSummary(
      slug: 'mark',
      name: 'Mark',
      testament: 'new',
      chapterCount: 16,
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async =>
      BibleChapter(
        bookSlug: bookSlug,
        bookName: 'Mark',
        number: chapter,
        verses: const [
          BibleVerse(
            number: 1,
            text: 'They came to the other side of the sea.',
          ),
        ],
      );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  for (final width in [390.0, 1440.0]) {
    testWidgets('dark shell surfaces at ${width.toInt()}px', (tester) async {
      await _pumpSized(
        tester,
        Size(width, 844),
        MaterialApp(
          theme: AppTheme.dark,
          home: AppShell(
            currentIndex: 0,
            onDestinationSelected: (_) {},
            child: const SizedBox.expand(),
          ),
        ),
      );

      _expectNoLightFills(tester);
      expect(_scaffoldFill(tester), AppColors.parchmentDark);
      _allowTestFontOverflow(tester);
    });

    testWidgets('dark Home surfaces at ${width.toInt()}px', (tester) async {
      await _pumpSized(
        tester,
        Size(width, 844),
        _scoped(
          const HomeScreen(),
          settings: const UserSettings(onboardingComplete: true),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoLightFills(tester);
      expect(_scaffoldFill(tester), AppColors.parchmentDark);
      _allowTestFontOverflow(tester);
    });

    testWidgets('dark Discipline reader surfaces at ${width.toInt()}px', (
      tester,
    ) async {
      await _pumpSized(
        tester,
        Size(width, 900),
        _scoped(
          null,
          router: GoRouter(
            initialLocation: '/chapter/mark/5',
            routes: [
              GoRoute(
                path: '/chapter/:book/:chapter',
                builder: (_, _) => const ChapterReaderScreen(),
              ),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      _expectNoLightFills(tester);
      expect(_scaffoldFill(tester), AppColors.parchmentDark);
      final body = _passageBodyColor(tester);
      expect(body, AppColors.parchment);
      _allowTestFontOverflow(tester);
    });

    testWidgets('dark Profile surfaces at ${width.toInt()}px', (tester) async {
      await _pumpSized(
        tester,
        Size(width, 1200),
        _scoped(const ProfileScreen()),
      );
      await tester.pumpAndSettle();

      _expectNoLightFills(tester);
      expect(_scaffoldFill(tester), AppColors.parchmentDark);
      _allowTestFontOverflow(tester);
    });

    testWidgets('dark Settings surfaces at ${width.toInt()}px', (tester) async {
      await _pumpSized(
        tester,
        Size(width, 1400),
        _scoped(const SettingsScreen()),
      );
      await tester.pumpAndSettle();

      expect(_scaffoldFill(tester), AppColors.parchmentDark);
      final fills = _fillColors(tester);
      expect(fills, isNot(contains(AppColors.surfaceLight)));
      expect(fills, isNot(contains(AppColors.cardLight)));
      // The Light option stays a parchment sample of that mode.
      expect(fills, contains(AppColors.parchment));
      _allowTestFontOverflow(tester);
    });
  }

  testWidgets('system dark at 1440px uses the dark gutter, not a light band', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await _pumpSized(
      tester,
      const Size(1440, 900),
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: AppShell(
          currentIndex: 0,
          onDestinationSelected: (_) {},
          child: const SizedBox.expand(),
        ),
      ),
    );

    expect(_scaffoldFill(tester), AppColors.parchmentDark);
    _expectNoLightFills(tester);
    _allowTestFontOverflow(tester);
  });

  testWidgets('system light at 1440px keeps a parchment gutter', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    await _pumpSized(
      tester,
      const Size(1440, 900),
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.system,
        home: AppShell(
          currentIndex: 0,
          onDestinationSelected: (_) {},
          child: const SizedBox.expand(),
        ),
      ),
    );

    expect(_scaffoldFill(tester), AppColors.parchment);
    _allowTestFontOverflow(tester);
  });
}

void _allowTestFontOverflow(WidgetTester tester) {
  Object? pending = tester.takeException();
  while (pending != null) {
    expect(
      '$pending',
      anyOf(contains('overflowed'), contains('Multiple exceptions')),
    );
    pending = tester.takeException();
  }
}

Widget _scoped(
  Widget? home, {
  GoRouter? router,
  UserSettings settings = const UserSettings(),
}) {
  return ProviderScope(
    overrides: [
      bibleContentServiceProvider.overrideWithValue(_FakeBibleContentService()),
      localStoreServiceProvider.overrideWithValue(
        InMemoryLocalStore(settings: settings),
      ),
      isGuestUserProvider.overrideWithValue(true),
    ],
    child: router == null
        ? MaterialApp(theme: AppTheme.dark, home: home)
        : MaterialApp.router(theme: AppTheme.dark, routerConfig: router),
  );
}

Future<void> _pumpSized(WidgetTester tester, Size size, Widget app) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(app);
}

Color _scaffoldFill(WidgetTester tester) {
  final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
  if (scaffold.backgroundColor != null) return scaffold.backgroundColor!;
  final context = tester.element(find.byType(Scaffold).first);
  return Theme.of(context).scaffoldBackgroundColor;
}

Set<Color> _fillColors(WidgetTester tester) {
  final colors = <Color>{};
  void visit(Element element) {
    final widget = element.widget;
    if (widget is Scaffold && widget.backgroundColor != null) {
      colors.add(widget.backgroundColor!);
    }
    if (widget is AppBar && widget.backgroundColor != null) {
      colors.add(widget.backgroundColor!);
    }
    if (widget is Material && widget.color != null) {
      colors.add(widget.color!);
    }
    if (widget is ColoredBox) colors.add(widget.color);
    if (widget is DecoratedBox) {
      final decoration = widget.decoration;
      if (decoration is BoxDecoration && decoration.color != null) {
        colors.add(decoration.color!);
      }
    }
    if (widget is NavigationBar && widget.backgroundColor != null) {
      colors.add(widget.backgroundColor!);
    }
    if (widget is NavigationRail && widget.backgroundColor != null) {
      colors.add(widget.backgroundColor!);
    }
    if (widget is NavigationBarTheme) {
      final background = widget.data.backgroundColor;
      final indicator = widget.data.indicatorColor;
      if (background != null) colors.add(background);
      if (indicator != null) colors.add(indicator);
    }
    if (widget is NavigationRail && widget.indicatorColor != null) {
      colors.add(widget.indicatorColor!);
    }
    element.visitChildren(visit);
  }

  visit(tester.element(find.byType(MaterialApp).first));
  return colors;
}

void _expectNoLightFills(WidgetTester tester) {
  final fills = _fillColors(tester).where(_isLightFill).toSet();
  expect(fills, isEmpty, reason: 'light fills: $fills');
}

Color? _passageBodyColor(WidgetTester tester) {
  final text = tester.widget<Text>(
    find
        .descendant(of: find.byType(PassageText), matching: find.byType(Text))
        .first,
  );
  final spans = (text.textSpan! as TextSpan).children!;
  return spans.whereType<TextSpan>().single.style?.color;
}
