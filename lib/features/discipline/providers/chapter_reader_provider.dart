import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/analytics_service.dart';
import '../../gamification/providers/streak_provider.dart';
import 'bible_content_provider.dart';
import 'discipline_provider.dart';

class ChapterReaderState {
  const ChapterReaderState({this.isMarkingRead = false});

  final bool isMarkingRead;
}

class ChapterReaderNotifier extends Notifier<ChapterReaderState> {
  @override
  ChapterReaderState build() => const ChapterReaderState();

  /// Saves the chapter and records the day. [keepStreakAsOf] is set when the
  /// reader accepted Grace Reset; it runs only once the chapter is saved.
  Future<bool> markAsRead(
    ChapterRef chapterRef, {
    DateTime? keepStreakAsOf,
  }) async {
    state = const ChapterReaderState(isMarkingRead: true);
    try {
      final bookName = await ref
          .read(disciplineProvider.notifier)
          .markChapterRead(chapterRef.book, chapterRef.chapter);
      final streak = ref.read(streakProvider.notifier);
      if (keepStreakAsOf != null) {
        await streak.invokeGraceReset(now: keepStreakAsOf);
      }
      await streak.recordReading(now: keepStreakAsOf);
      // Counted only once every save worked, so a retry can't count twice.
      ref
          .read(analyticsServiceProvider)
          .chapterRead(
            book: bookName,
            chapter: chapterRef.chapter,
            plan: ref.read(disciplineProvider).activePlan.name,
          );
      return true;
    } catch (_) {
      return false;
    } finally {
      state = const ChapterReaderState();
    }
  }
}

final chapterReaderProvider =
    NotifierProvider<ChapterReaderNotifier, ChapterReaderState>(
      ChapterReaderNotifier.new,
    );
