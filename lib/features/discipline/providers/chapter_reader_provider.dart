import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  Future<bool> markAsRead(ChapterRef chapterRef) async {
    state = const ChapterReaderState(isMarkingRead: true);
    try {
      await ref
          .read(disciplineProvider.notifier)
          .markChapterRead(chapterRef.book, chapterRef.chapter);
      await ref.read(streakProvider.notifier).recordReading();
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
