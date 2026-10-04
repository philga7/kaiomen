import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kindling/core/constants/app_strings.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/screens/chapter_reader_screen.dart';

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

class _FakeBibleContentService implements BibleContentService {
  _FakeBibleContentService(this._chapters);

  final List<BibleChapter> _chapters;
  final requests = <(String, int)>[];

  @override
  Future<List<BibleBook>> loadBooks() async => const [];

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

Widget _buildApp(_FakeBibleContentService service, String initialLocation) {
  return ProviderScope(
    overrides: [bibleContentServiceProvider.overrideWithValue(service)],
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
    await tester.pumpAndSettle();

    expect(find.text('Mark 99'), findsOneWidget);
    expect(find.text(AppStrings.chapterLoadError), findsOneWidget);

    await tester.tap(find.text(AppStrings.backToHome));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(find.text(AppStrings.chapterLoadError), findsNothing);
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
    expect(find.text(AppStrings.markAsRead), findsOneWidget);
    final opacity = tester.widget<AnimatedOpacity>(
      find.ancestor(
        of: find.text(AppStrings.markAsRead),
        matching: find.byType(AnimatedOpacity),
      ),
    );
    expect(opacity.opacity, 1);
  });
}
