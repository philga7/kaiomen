import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/story_service.dart';
import '../../discipline/models/bible_text.dart';
import '../../discipline/providers/bible_content_provider.dart';
import '../models/story.dart';
import 'big_story_provider.dart';

final storyServiceProvider = Provider<StoryService>((ref) => StoryService());

/// The live stories in reading order: the catalog's, never above
/// [bigStoryLength].
final storyCatalogProvider = FutureProvider.autoDispose<List<StorySummary>>((
  ref,
) async {
  final catalog = await ref.watch(storyServiceProvider).loadCatalog();
  return List.unmodifiable(catalog.take(bigStoryLength));
}, retry: (_, _) => null);

/// The story number a route id spells, or null. Only the plain spelling
/// counts: results and XP are saved under the route id.
int? storyNumber(String routeId) {
  final number = int.tryParse(routeId);
  return number == null || '$number' != routeId ? null : number;
}

/// A live story and how many are live.
typedef LiveStory = ({Story story, int total});

/// The story at a route id. Fails for anything but a live story, so a typed
/// address such as `/quiz/7` or `/quiz/01` opens nothing.
final storyProvider = FutureProvider.autoDispose.family<LiveStory, String>((
  ref,
  routeId,
) async {
  final id = storyNumber(routeId);
  if (id == null) throw FormatException('Not a story id', routeId);
  final service = ref.watch(storyServiceProvider);
  // The service keeps a catalog it has read, and reads again after a failure.
  final catalog = await service.loadCatalog();
  return (
    story: await service.loadStory(id),
    total: min(catalog.length, bigStoryLength),
  );
  // Bundled asset: retrying a missing or broken file on a timer never helps.
}, retry: (_, _) => null);

/// Such as `Mark 1:1–20`, with book names from the bundled Bible index.
final storyReferenceProvider = FutureProvider.autoDispose
    .family<String, String>((ref, routeId) async {
      final bible = ref.watch(bibleContentServiceProvider);
      final live = await ref.watch(storyProvider(routeId).future);
      final books = await bible.loadBooks();
      return [
        for (final passage in live.story.passages) _reference(books, passage),
      ].join('; ');
    }, retry: (_, _) => null);

/// One passage's reference and its verses from the bundled WEB text.
typedef StorySection = ({String reference, List<BibleVerse> verses});

final storyTextProvider = FutureProvider.autoDispose
    .family<List<StorySection>, String>((ref, routeId) async {
      final bible = ref.watch(bibleContentServiceProvider);
      final live = await ref.watch(storyProvider(routeId).future);
      final books = await bible.loadBooks();
      final sections = <StorySection>[];
      for (final passage in live.story.passages) {
        final start = _spot(passage.start);
        final end = _spot(passage.end);
        final verses = <BibleVerse>[];
        for (var number = start.chapter; number <= end.chapter; number++) {
          final chapter = await bible.loadChapter(passage.book, number);
          verses.addAll(
            chapter.verses.where(
              (verse) =>
                  (number > start.chapter || verse.number >= start.verse) &&
                  (number < end.chapter || verse.number <= end.verse),
            ),
          );
        }
        sections.add((
          reference: _reference(books, passage),
          verses: List.unmodifiable(verses),
        ));
      }
      return List.unmodifiable(sections);
    }, retry: (_, _) => null);

/// Title for the story at route id [storyId], for the reading history.
String storyTitleFor(String storyId, List<StorySummary> catalog) {
  for (final story in catalog) {
    if ('${story.id}' == storyId) return story.title;
  }
  return AppStrings.ledgerStoryFallbackTitle(storyId);
}

({int chapter, int verse}) _spot(String text) {
  final parts = text.split(':');
  return (chapter: int.parse(parts[0]), verse: int.parse(parts[1]));
}

String _reference(List<BibleBookSummary> books, StoryPassage passage) {
  final book = books.firstWhere((book) => book.slug == passage.book).name;
  final start = _spot(passage.start);
  final end = _spot(passage.end);
  final from = '$book ${passage.start}';
  if (passage.start == passage.end) return from;
  return start.chapter == end.chapter
      ? '$from–${end.verse}'
      : '$from–${passage.end}';
}
