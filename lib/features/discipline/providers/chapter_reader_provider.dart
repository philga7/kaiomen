import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Chapter read state until DisciplineProvider / Hive are wired.
class ChapterReaderState {
  const ChapterReaderState({this.isMarkingRead = false});

  final bool isMarkingRead;
}

class ChapterReaderNotifier extends Notifier<ChapterReaderState> {
  @override
  ChapterReaderState build() => const ChapterReaderState();

  Future<bool> markAsRead() async {
    state = const ChapterReaderState(isMarkingRead: true);
    // TODO: wire DisciplineProvider.markChapterRead(book, chapter)
    state = const ChapterReaderState();
    return true;
  }
}

final chapterReaderProvider =
    NotifierProvider<ChapterReaderNotifier, ChapterReaderState>(
      ChapterReaderNotifier.new,
    );
