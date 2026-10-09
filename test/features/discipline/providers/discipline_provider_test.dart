import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:kindling/core/services/bible_content_service.dart';
import 'package:kindling/core/services/local_store_service.dart';
import 'package:kindling/features/discipline/models/bible_text.dart';
import 'package:kindling/features/discipline/models/discipline_progress.dart';
import 'package:kindling/features/discipline/providers/bible_content_provider.dart';
import 'package:kindling/features/discipline/providers/discipline_provider.dart';

class _FakeBibleContentService implements BibleContentService {
  @override
  Future<List<BibleBook>> loadBooks() async => [
    _book('genesis', 'Genesis', 2),
    _book('song-of-solomon', 'Song of Solomon', 2),
    _book('revelation', 'Revelation', 2),
  ];

  @override
  Future<BibleChapter> loadChapter(String bookSlug, int chapter) =>
      throw UnimplementedError();

  static BibleBook _book(String slug, String name, int chapterCount) {
    return BibleBook(
      slug: slug,
      name: name,
      testament: 'old',
      chapters: [
        for (var number = 1; number <= chapterCount; number++)
          BibleChapter(
            bookSlug: slug,
            bookName: name,
            number: number,
            verses: const [],
          ),
      ],
    );
  }
}

void main() {
  late Directory tempDir;
  const store = LocalStoreService();

  ProviderContainer createContainer() {
    final container = ProviderContainer(
      overrides: [
        bibleContentServiceProvider.overrideWithValue(
          _FakeBibleContentService(),
        ),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('discipline_provider_test');
    Hive.init(tempDir.path);
    await LocalStoreService.init();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await tempDir.delete(recursive: true);
  });

  test('starts from the progress saved in Hive', () async {
    const saved = DisciplineProgress(
      currentBook: 'Song of Solomon',
      currentChapter: 2,
      completedChapters: ['Song of Solomon_1'],
    );
    await store.writeDisciplineProgress(saved);

    final progress = createContainer().read(disciplineProvider);

    expect(progress.toMap(), saved.toMap());
  });

  test('marking a chapter by slug persists its name key offline', () async {
    await createContainer()
        .read(disciplineProvider.notifier)
        .markChapterRead('song-of-solomon', 2);
    await Hive.close();
    await LocalStoreService.init();

    final progress = createContainer().read(disciplineProvider);

    expect(progress.completedChapters, ['Song of Solomon_2']);
  });

  test('slugs match regardless of case, like the chapter route', () async {
    final container = createContainer();

    await container
        .read(disciplineProvider.notifier)
        .markChapterRead('Song-Of-Solomon', 1);

    expect(container.read(disciplineProvider).completedChapters, [
      'Song of Solomon_1',
    ]);
  });

  test('marking the same chapter twice records it once', () async {
    final container = createContainer();
    final notifier = container.read(disciplineProvider.notifier);

    await notifier.markChapterRead('revelation', 1);
    await notifier.markChapterRead('revelation', 1);

    expect(container.read(disciplineProvider).completedChapters, [
      'Revelation_1',
    ]);
  });

  test('overlapping marks are both saved in order', () async {
    final container = createContainer();
    final notifier = container.read(disciplineProvider.notifier);

    await Future.wait([
      notifier.markChapterRead('genesis', 1),
      notifier.markChapterRead('genesis', 2),
    ]);

    final saved = store.readDisciplineProgress();
    expect(saved.completedChapters, ['Genesis_1', 'Genesis_2']);
    expect(saved.currentBook, 'Song of Solomon');
    expect(saved.currentChapter, 1);
    expect(container.read(disciplineProvider).toMap(), saved.toMap());
  });

  test('marking the current chapter advances to the next chapter', () async {
    final container = createContainer();

    await container
        .read(disciplineProvider.notifier)
        .markChapterRead('genesis', 1);

    final progress = container.read(disciplineProvider);
    expect(progress.currentBook, 'Genesis');
    expect(progress.currentChapter, 2);
  });

  test('finishing a book advances to chapter 1 of the next book', () async {
    await store.writeDisciplineProgress(
      const DisciplineProgress(currentBook: 'Genesis', currentChapter: 2),
    );
    final container = createContainer();

    await container
        .read(disciplineProvider.notifier)
        .markChapterRead('genesis', 2);

    final progress = container.read(disciplineProvider);
    expect(progress.currentBook, 'Song of Solomon');
    expect(progress.currentChapter, 1);
  });

  test('finishing the last chapter of the plan stays put', () async {
    await store.writeDisciplineProgress(
      const DisciplineProgress(currentBook: 'Revelation', currentChapter: 2),
    );
    final container = createContainer();

    await container
        .read(disciplineProvider.notifier)
        .markChapterRead('revelation', 2);

    final progress = container.read(disciplineProvider);
    expect(progress.currentBook, 'Revelation');
    expect(progress.currentChapter, 2);
    expect(progress.completedChapters, ['Revelation_2']);
  });

  test(
    'marking a chapter other than the current one keeps the position',
    () async {
      final container = createContainer();

      await container
          .read(disciplineProvider.notifier)
          .markChapterRead('revelation', 1);

      final progress = container.read(disciplineProvider);
      expect(progress.currentBook, 'Genesis');
      expect(progress.currentChapter, 1);
      expect(progress.completedChapters, ['Revelation_1']);
    },
  );

  test('an unknown book throws and saves nothing', () async {
    final container = createContainer();

    await expectLater(
      container
          .read(disciplineProvider.notifier)
          .markChapterRead('hezekiah', 1),
      throwsA(isA<BibleContentNotFoundException>()),
    );

    expect(container.read(disciplineProvider).completedChapters, isEmpty);
    expect(store.readDisciplineProgress().completedChapters, isEmpty);
  });

  test('a failed mark does not block the next one', () async {
    final container = createContainer();
    final notifier = container.read(disciplineProvider.notifier);

    await expectLater(
      notifier.markChapterRead('hezekiah', 1),
      throwsA(isA<BibleContentNotFoundException>()),
    );
    await notifier.markChapterRead('genesis', 1);

    expect(store.readDisciplineProgress().completedChapters, ['Genesis_1']);
  });

  test('a chapter past the end of the book throws and saves nothing', () async {
    final container = createContainer();

    await expectLater(
      container.read(disciplineProvider.notifier).markChapterRead('genesis', 9),
      throwsA(isA<BibleContentNotFoundException>()),
    );

    expect(store.readDisciplineProgress().completedChapters, isEmpty);
  });

  test('the current chapter resolves to its route slug', () async {
    await store.writeDisciplineProgress(
      const DisciplineProgress(
        currentBook: 'Song of Solomon',
        currentChapter: 2,
      ),
    );

    final chapterRef = await createContainer().read(
      disciplineCurrentChapterProvider.future,
    );

    expect(chapterRef, (book: 'song-of-solomon', chapter: 2));
  });

  test('the current chapter follows progress after marking read', () async {
    final container = createContainer();
    expect(await container.read(disciplineCurrentChapterProvider.future), (
      book: 'genesis',
      chapter: 1,
    ));

    await container
        .read(disciplineProvider.notifier)
        .markChapterRead('genesis', 1);

    expect(await container.read(disciplineCurrentChapterProvider.future), (
      book: 'genesis',
      chapter: 2,
    ));
  });

  test('a saved book name with no matching book is an error', () async {
    await store.writeDisciplineProgress(
      const DisciplineProgress(currentBook: 'Hezekiah'),
    );

    await expectLater(
      createContainer().read(disciplineCurrentChapterProvider.future),
      throwsA(anything),
    );
  });
}
