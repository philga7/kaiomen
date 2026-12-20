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
import 'package:kindling/shared/widgets/passage_text.dart';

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

// Long enough to scroll well past the viewport at 1248x671 and 390x844.
final _scrollingChapter = BibleChapter(
  bookSlug: 'genesis',
  bookName: 'Genesis',
  number: 2,
  verses: [
    for (var number = 1; number <= 25; number++)
      BibleVerse(
        number: number,
        text:
            'The man and his wife were both naked, and they were not '
            'ashamed. God blessed the seventh day, and made it holy.',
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
    // Verse numbers are superscripts now; semantics keep them (KIN-171).
    expect(
      find.bySemanticsLabel('1 They came to the other side of the sea.'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        '2 When he had come out of the boat, a man met him.',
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
    expect(find.textContaining('· 100%'), findsOneWidget);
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

    expect(find.textContaining('· 0%'), findsOneWidget);
    expect(_markAsReadOpacity(tester), 0);

    tester.view.physicalSize = const Size(800, 10000);
    await tester.pumpAndSettle();

    expect(find.textContaining('· 100%'), findsOneWidget);
    expect(_markAsReadOpacity(tester), 1);
  });

  for (final size in const [Size(1248, 671), Size(390, 844)]) {
    final label = '${size.width.toInt()}x${size.height.toInt()}';

    testWidgets('$label: Mark as Read never covers a verse just short of the '
        'end (KIN-178)', (tester) async {
      await _pumpLongChapter(tester, size);

      for (final fraction in const [0.95, 0.97, 0.98]) {
        await _scrollTo(tester, fraction);
        // Inline, the button may still be below the fold (not built).
        if (find.text(AppStrings.markAsRead).evaluate().isEmpty) continue;
        expect(_markAsReadOpacity(tester), 1, reason: 'shown at $fraction');

        final button = _markAsReadRect(tester);
        final viewport = tester.getRect(find.byType(ListView));
        for (final verse in find.byType(PassageText).evaluate()) {
          final rect = tester.getRect(find.byWidget(verse.widget));
          final onScreen = rect.intersect(viewport);
          if (onScreen.isEmpty || onScreen.height <= 0) continue;
          expect(
            rect.overlaps(button),
            isFalse,
            reason: 'button $button covers verse $rect at $fraction',
          );
        }
      }
    });

    testWidgets('$label: at 100% the last verse, Mark as Read and CHAPTER '
        'PROGRESS stack without overlap (KIN-178)', (tester) async {
      await _pumpLongChapter(tester, size);
      await _scrollTo(tester, 1);

      final lastVerse = tester.getRect(find.byType(PassageText).last);
      final button = _markAsReadRect(tester);
      final footerLabel = tester.getRect(find.text(AppStrings.chapterProgress));

      expect(find.textContaining('· 100%'), findsOneWidget);
      expect(lastVerse.bottom, lessThanOrEqualTo(button.top));
      expect(button.bottom, lessThanOrEqualTo(footerLabel.top));
    });
  }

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

/// Mark as Read sits inline at the end of the list (KIN-178), so the
/// ListView may not have built it yet; an unbuilt button is not shown.
double _markAsReadOpacity(WidgetTester tester) {
  final label = find.text(AppStrings.markAsRead, skipOffstage: false);
  if (label.evaluate().isEmpty) return 0;
  return tester
      .widget<AnimatedOpacity>(
        find.ancestor(of: label, matching: find.byType(AnimatedOpacity)),
      )
      .opacity;
}

Future<void> _pumpLongChapter(WidgetTester tester, Size size) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  addTearDown(tester.view.reset);
  final service = _FakeBibleContentService([_scrollingChapter]);
  await tester.pumpWidget(_buildApp(service, '/chapter/genesis/2'));
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, double fraction) async {
  final position = tester
      .state<ScrollableState>(find.byType(Scrollable).first)
      .position;
  // The lazy list grows its extent as the end builds, so a reader (and this
  // helper) settles on the end after a few jumps.
  for (var i = 0; i < 5; i++) {
    final target = position.maxScrollExtent * fraction;
    if (i > 0 && position.pixels == target) break;
    position.jumpTo(target);
    await tester.pumpAndSettle();
  }
}

Rect _markAsReadRect(WidgetTester tester) => tester.getRect(
  find
      .ancestor(
        of: find.text(AppStrings.markAsRead),
        matching: find.byType(Material),
      )
      .first,
);
