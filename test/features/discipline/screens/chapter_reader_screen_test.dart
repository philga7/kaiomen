import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';
import 'package:kindling/features/gamification/models/user_stats.dart';
import 'package:kindling/features/settings/models/user_settings.dart';

const _mark5 = BibleChapter(
  bookSlug: 'mark',
  bookName: 'Mark',
  number: 5,
  verses: [
    BibleVerse(number: 1, text: 'They came to the other side of the sea.'),
    BibleVerse(
      number: 2,
      text: 'When he had come out of the boat, a man met him.',
    ),
  ],
);

const _psalm117 = BibleChapter(
  bookSlug: 'psalms',
  bookName: 'Psalms',
  number: 117,
  verses: [BibleVerse(number: 1, text: 'Praise the LORD, all you nations!')],
);

final _longChapter = BibleChapter(
  bookSlug: 'mark',
  bookName: 'Mark',
  number: 1,
  verses: [
    for (var number = 1; number <= 12; number++)
      BibleVerse(
        number: number,
        text: 'The beginning of the Good News of Jesus Christ, the Son of God.',
      ),
  ],
);

class _FakeBibleContentService implements BibleContentService {
  _FakeBibleContentService(this._chapters);

  @override
  final int parsedBookCacheLimit = 3;

  final List<BibleChapter> _chapters;
  final requests = <(String, int)>[];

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
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) async {
    requests.add((bookSlug, chapter));
    for (final candidate in _chapters) {
      if (candidate.bookSlug == bookSlug && candidate.number == chapter) {
        return candidate;
      }
    }
    throw BibleContentNotFoundException(bookSlug, chapter);
  }
}

class _InMemoryLocalStore implements LocalStoreService {
  DisciplineProgress _discipline = const DisciplineProgress();
  UserStats stats = const UserStats();

  @override
  UserSettings readSettings() => const UserSettings();

  @override
  UserStats readStats() => stats;

  @override
  Future<void> writeStats(UserStats value) async {
    stats = value;
  }

  @override
  DisciplineProgress readDisciplineProgress() => _discipline;

  @override
  Future<void> writeDisciplineProgress(DisciplineProgress progress) async {
    _discipline = progress;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FailingLocalStore extends _InMemoryLocalStore {
  @override
  Future<void> writeDisciplineProgress(DisciplineProgress progress) =>
      Future.error(StateError('disk full'));
}

Widget _buildApp(
  _FakeBibleContentService service,
  String initialLocation, {
  LocalStoreService? store,
}) {
  return ProviderScope(
    overrides: [
      bibleContentServiceProvider.overrideWithValue(service),
      localStoreServiceProvider.overrideWithValue(
        store ?? _InMemoryLocalStore(),
      ),
    ],
    child: MaterialApp.router(
      routerConfig: GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: '/chapter/:book/:chapter',
            builder: (context, state) => const ChapterReaderScreen(),
          ),
          GoRoute(
            path: '/home',
            builder: (context, state) => const Text('home'),
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets('renders the bundled chapter text for /chapter/mark/5', (
    tester,
  ) async {
    final service = _FakeBibleContentService(const [_mark5]);

    await tester.pumpWidget(_buildApp(service, '/chapter/mark/5'));
    await tester.pumpAndSettle();

    expect(find.text('Mark 5'), findsOneWidget);
    expect(
      find.text(
        '1 They came to the other side of the sea.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.text(
        '2 When he had come out of the boat, a man met him.',
        findRichText: true,
      ),
      findsOneWidget,
    );
    expect(
      find.textContaining('region of the Gerasenes', findRichText: true),
      findsNothing,
    );
    expect(service.requests, [('mark', 5)]);
  });

  testWidgets('shows the error state and navigates home when loading fails', (
    tester,
  ) async {
    final service = _FakeBibleContentService(const []);

    await tester.pumpWidget(_buildApp(service, '/chapter/mark/99'));
    await tester.pump();

    expect(find.text('Mark 99'), findsOneWidget);
    expect(find.text(AppStrings.chapterLoadError), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(service.requests, [('mark', 99)]);

    await tester.tap(find.text(AppStrings.backToHome));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text(AppStrings.chapterLoadError), findsNothing);
  });

  testWidgets('error title spells out a hyphenated book slug', (tester) async {
    final service = _FakeBibleContentService(const []);

    await tester.pumpWidget(_buildApp(service, '/chapter/song-of-solomon/99'));
    await tester.pump();

    expect(find.text('Song Of Solomon 99'), findsOneWidget);
    expect(find.text(AppStrings.chapterLoadError), findsOneWidget);
  });

  testWidgets(
    'shows the error state for a non-numeric chapter without loading',
    (tester) async {
      final service = _FakeBibleContentService(const [_mark5]);

      await tester.pumpWidget(_buildApp(service, '/chapter/mark/abc'));
      await tester.pumpAndSettle();

      expect(find.text('Mark abc'), findsOneWidget);
      expect(find.text(AppStrings.chapterLoadError), findsOneWidget);
      expect(service.requests, isEmpty);
    },
  );

  testWidgets('a chapter that fits on screen shows Mark as Read and 100%', (
    tester,
  ) async {
    final service = _FakeBibleContentService(const [_psalm117]);

    await tester.pumpWidget(_buildApp(service, '/chapter/psalms/117'));
    await tester.pumpAndSettle();

    expect(find.text('Psalms 117'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(_markAsReadOpacity(tester), 1);
  });

  testWidgets('a chapter that starts fitting after a resize shows 100%', (
    tester,
  ) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(800, 600);
    addTearDown(tester.view.reset);
    final service = _FakeBibleContentService([_longChapter]);

    await tester.pumpWidget(_buildApp(service, '/chapter/mark/1'));
    await tester.pumpAndSettle();

    expect(find.text('0%'), findsOneWidget);
    expect(_markAsReadOpacity(tester), 0);

    tester.view.physicalSize = const Size(800, 10000);
    await tester.pumpAndSettle();

    expect(find.text('100%'), findsOneWidget);
    expect(_markAsReadOpacity(tester), 1);
  });

  testWidgets('Mark as Read saves the chapter and returns home', (
    tester,
  ) async {
    final store = _InMemoryLocalStore();
    final service = _FakeBibleContentService(const [_mark5]);

    await tester.pumpWidget(
      _buildApp(service, '/chapter/mark/5', store: store),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.markAsRead));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(store.readDisciplineProgress().completedChapters, ['Mark_5']);
    expect(store.stats.streakCount, 1);
  });

  testWidgets('a failed save stays on the chapter and says so', (tester) async {
    final service = _FakeBibleContentService(const [_mark5]);

    await tester.pumpWidget(
      _buildApp(service, '/chapter/mark/5', store: _FailingLocalStore()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.markAsRead));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsNothing);
    expect(find.text('Mark 5'), findsOneWidget);
    expect(find.text(AppStrings.markAsReadError), findsOneWidget);
    expect(
      tester
          .widget<IgnorePointer>(
            find
                .ancestor(
                  of: find.text(AppStrings.markAsRead),
                  matching: find.byType(IgnorePointer),
                )
                .first,
          )
          .ignoring,
      isFalse,
    );
  });
}

double _markAsReadOpacity(WidgetTester tester) {
  return tester
      .widget<AnimatedOpacity>(
        find.ancestor(
          of: find.text(AppStrings.markAsRead),
          matching: find.byType(AnimatedOpacity),
        ),
      )
      .opacity;
}
