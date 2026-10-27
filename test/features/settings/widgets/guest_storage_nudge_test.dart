import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/core/theme/app_theme.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/gamification/screens/home_screen.dart';
import 'package:kindling/features/gamification/screens/profile_screen.dart';
import 'package:kindling/features/settings/models/user_settings.dart';
import 'package:kindling/features/settings/providers/guest_storage_nudge_provider.dart';

import '../../../support/in_memory_local_store.dart';

class _FakeBibleContentService implements BibleContentService {
  @override
  Future<List<BibleBook>> loadBooks() async => [
    BibleBook(
      slug: 'mark',
      name: 'Mark',
      testament: 'new',
      chapters: [
        for (var number = 1; number <= 16; number++)
          BibleChapter(
            bookSlug: 'mark',
            bookName: 'Mark',
            number: number,
            verses: const [],
          ),
      ],
    ),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async =>
      BibleChapter(
        bookSlug: bookSlug,
        bookName: 'Mark',
        number: chapter,
        verses: const [BibleVerse(number: 1, text: 'Verse')],
      );
}

class _SeededDisciplineStore extends InMemoryLocalStore {
  _SeededDisciplineStore({
    super.settings,
    required List<String> completedChapters,
  }) {
    _discipline = DisciplineProgress(
      currentBook: 'Mark',
      currentChapter: 5,
      completedChapters: completedChapters,
    );
  }

  late DisciplineProgress _discipline;

  @override
  DisciplineProgress readDisciplineProgress() => _discipline;

  @override
  Future<void> writeDisciplineProgress(DisciplineProgress progress) async {
    _discipline = progress;
  }
}

Future<void> _pumpProfile(
  WidgetTester tester,
  InMemoryLocalStore store, {
  bool isGuest = true,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localStoreServiceProvider.overrideWithValue(store),
        bibleContentServiceProvider.overrideWithValue(
          _FakeBibleContentService(),
        ),
        isGuestUserProvider.overrideWithValue(isGuest),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        home: const ProfileScreen(),
      ),
    ),
  );
}

Future<void> _pumpHome(
  WidgetTester tester,
  InMemoryLocalStore store, {
  bool isGuest = true,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const HomeScreen()),
      GoRoute(
        path: '/sign-in',
        builder: (_, _) => const Scaffold(body: Text('sign-in')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localStoreServiceProvider.overrideWithValue(store),
        bibleContentServiceProvider.overrideWithValue(
          _FakeBibleContentService(),
        ),
        isGuestUserProvider.overrideWithValue(isGuest),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light,
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Profile shows nudge for guests', (tester) async {
    await _pumpProfile(tester, InMemoryLocalStore());

    expect(find.text(AppStrings.guestStorageNudgeTitle), findsOneWidget);
    expect(find.byTooltip(AppStrings.guestStorageNudgeDismiss), findsNothing);
  });

  testWidgets('Profile hides nudge when not a guest', (tester) async {
    await _pumpProfile(tester, InMemoryLocalStore(), isGuest: false);

    expect(find.text(AppStrings.guestStorageNudgeTitle), findsNothing);
  });

  testWidgets('Home hides nudge before 3 completed chapters', (tester) async {
    final store = _SeededDisciplineStore(completedChapters: const ['Mark_1']);
    await _pumpHome(tester, store);

    expect(find.text(AppStrings.guestStorageNudgeTitle), findsNothing);
  });

  testWidgets('Home shows nudge at 3 chapters and dismiss hides it', (
    tester,
  ) async {
    final store = _SeededDisciplineStore(
      completedChapters: const ['Mark_1', 'Mark_2', 'Mark_3'],
    );
    await _pumpHome(tester, store);

    expect(find.text(AppStrings.guestStorageNudgeTitle), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.guestStorageNudgeDismiss));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.guestStorageNudgeTitle), findsNothing);
    expect(store.settings.guestNudgeHomeDismissedAt, isNotNull);
  });

  testWidgets('Home re-shows nudge after 7-day cooldown', (tester) async {
    final dismissed = DateTime.now().toUtc().subtract(const Duration(days: 8));
    final store = _SeededDisciplineStore(
      settings: UserSettings(guestNudgeHomeDismissedAt: dismissed),
      completedChapters: const ['Mark_1', 'Mark_2', 'Mark_3'],
    );
    await _pumpHome(tester, store);

    expect(find.text(AppStrings.guestStorageNudgeTitle), findsOneWidget);
  });

  testWidgets('Home nudge CTA pushes /sign-in without blocking the screen', (
    tester,
  ) async {
    final store = _SeededDisciplineStore(
      completedChapters: const ['Mark_1', 'Mark_2', 'Mark_3'],
    );
    await _pumpHome(tester, store);

    expect(find.byType(HomeScreen), findsOneWidget);
    await tester.tap(find.text(AppStrings.guestStorageNudgeCta));
    await tester.pumpAndSettle();

    expect(find.text('sign-in'), findsOneWidget);
  });
}
