import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/services/local_store_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../big_story/models/story.dart';
import '../../big_story/providers/story_provider.dart';
import '../../gamification/providers/streak_provider.dart';
import '../models/ledger_entry.dart';

/// The reader's history, newest first (KIN-170).
class LedgerLog {
  LedgerLog(Iterable<LedgerEntry> entries)
    : entries = List.unmodifiable(
        _storiesOncePerDay(entries.toList()..sort(_newestFirst)),
      );

  /// Every entry, newest first: by [LedgerEntry.date], then by when it was
  /// recorded. A story finished on two devices on one day shows once.
  final List<LedgerEntry> entries;

  /// The [count] newest entries.
  List<LedgerEntry> recent(int count) =>
      entries.take(count < 0 ? 0 : count).toList();

  /// Entries grouped by local month (`YYYY-MM`), newest month first, each
  /// month newest first.
  Map<String, List<LedgerEntry>> byMonth() {
    final months = <String, List<LedgerEntry>>{};
    for (final entry in entries) {
      months.putIfAbsent(entry.month, () => []).add(entry);
    }
    return {
      for (final month in months.entries)
        month.key: List.unmodifiable(month.value),
    };
  }

  bool containsId(String id) => entries.any((entry) => entry.id == id);

  /// Keeps the first finish of each day, as one device does (KIN-180).
  static List<LedgerEntry> _storiesOncePerDay(List<LedgerEntry> newestFirst) {
    final seen = <(String, String)>{};
    return [
      for (final entry in newestFirst.reversed)
        if (entry.kind != LedgerEntryKind.storyCompleted ||
            seen.add((entry.date, entry.title)))
          entry,
    ].reversed.toList();
  }

  static int _newestFirst(LedgerEntry a, LedgerEntry b) {
    final byDate = b.date.compareTo(a.date);
    if (byDate != 0) return byDate;
    return b.recordedAt.compareTo(a.recordedAt);
  }
}

/// Append-only reading history. Reads Hive only; no Firestore.
///
/// Callers that log alongside another save should treat a failed log write
/// as non-fatal: the reader's progress is already saved.
class LedgerNotifier extends Notifier<LedgerLog> {
  final _random = Random();

  @override
  LedgerLog build() =>
      LedgerLog(ref.watch(localStoreServiceProvider).readLedgerEntries());

  DateTime _now() => ref.read(streakClockProvider)();

  Future<void> recordChapterRead({
    required String bookName,
    required int chapter,
    required int xp,
  }) => _record(
    kind: LedgerEntryKind.chapterRead,
    title: AppStrings.ledgerChapterTitle(bookName, chapter),
    xp: xp,
  );

  /// Logs finishing [storyId], once per story per calendar day (KIN-180).
  /// Matched by day and title, so rows saved earlier with random ids count.
  Future<void> recordStoryCompleted({
    required String storyId,
    int xp = 0,
  }) async {
    final date = DateUtils.isoDay(_now());
    final title = await _storyTitle(storyId);
    final logged = state.entries.any(
      (entry) =>
          entry.kind == LedgerEntryKind.storyCompleted &&
          entry.date == date &&
          entry.title == title,
    );
    if (logged) return;
    await _record(
      kind: LedgerEntryKind.storyCompleted,
      title: title,
      xp: xp,
      date: date,
    );
  }

  /// [xp] is what this finish paid, so a retake that earns nothing logs 0.
  Future<void> recordQuizScored({
    required String storyId,
    required int correctCount,
    required int questionCount,
    required int xp,
  }) async => _record(
    kind: LedgerEntryKind.quizScored,
    title: await _storyTitle(storyId),
    detail: AppStrings.ledgerQuizDetail(correctCount, questionCount),
    xp: xp,
  );

  /// The catalog's title. The story screens have loaded it by the time they
  /// log; if it can't be read, the row still saves as "Story N".
  Future<String> _storyTitle(String storyId) async {
    List<StorySummary> catalog;
    try {
      catalog = await ref.read(storyServiceProvider).loadCatalog();
    } catch (_) {
      catalog = const [];
    }
    return storyTitleFor(storyId, catalog);
  }

  /// Logs [sabbath] as a rest day, once per calendar day.
  Future<void> recordRestDay(DateTime sabbath) async {
    final date = DateUtils.isoDay(sabbath);
    final id = 'rest-$date';
    if (state.containsId(id)) return;
    await _record(
      kind: LedgerEntryKind.restDay,
      title: AppStrings.ledgerRestDayTitle,
      date: date,
      id: id,
    );
  }

  /// Adds the entry in memory, then saves it. A failed save takes the entry
  /// back out of memory and rethrows (as in KIN-148).
  Future<void> _record({
    required LedgerEntryKind kind,
    required String title,
    String? detail,
    int? xp,
    String? date,
    String? id,
  }) async {
    final now = _now();
    final entry = LedgerEntry(
      id: id ?? _newId(kind, now),
      date: date ?? DateUtils.isoDay(now),
      kind: kind,
      title: title,
      detail: detail,
      xp: xp,
      recordedAt: now,
    );
    state = LedgerLog([...state.entries, entry]);
    try {
      await ref.read(localStoreServiceProvider).writeLedgerEntry(entry);
    } catch (_) {
      state = LedgerLog(state.entries.where((e) => e.id != entry.id));
      rethrow;
    }
  }

  String _newId(LedgerEntryKind kind, DateTime now) {
    final suffix = _random.nextInt(0xFFFFFFFF).toRadixString(36);
    return '${kind.name}-${now.microsecondsSinceEpoch}-$suffix';
  }
}

final ledgerProvider = NotifierProvider<LedgerNotifier, LedgerLog>(
  LedgerNotifier.new,
);
