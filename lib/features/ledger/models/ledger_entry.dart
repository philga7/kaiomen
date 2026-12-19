/// What a [LedgerEntry] records.
enum LedgerEntryKind { chapterRead, storyCompleted, quizScored, restDay }

/// One dated line in the reader's history (KIN-170).
///
/// Stored one per Hive key (its [id]) in the `ledger` box. The map holds only
/// strings and ints, so KIN-18 can sync it to Firestore without a migration.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.date,
    required this.kind,
    required this.title,
    required this.recordedAt,
    this.detail,
    this.xp,
  });

  factory LedgerEntry.fromMap(Map<String, dynamic> map) {
    return LedgerEntry(
      id: map['id'] as String,
      date: map['date'] as String,
      kind: LedgerEntryKind.values.byName(map['kind'] as String),
      title: map['title'] as String? ?? '',
      detail: map['detail'] as String?,
      xp: (map['xp'] as num?)?.toInt(),
      recordedAt: DateTime.fromMicrosecondsSinceEpoch(
        (map['recorded_at'] as num?)?.toInt() ?? 0,
      ),
    );
  }

  /// Stable, unique id. Rest days use `rest-YYYY-MM-DD` so a day logs once.
  final String id;

  /// Local calendar date, `YYYY-MM-DD`.
  final String date;

  final LedgerEntryKind kind;

  /// For example "Genesis 1" or "The Arrival".
  final String title;

  /// For example "Quiz 2 of 2". Null when there is nothing to add.
  final String? detail;

  /// XP this activity paid. 0 when it paid none; null for a rest day.
  final int? xp;

  /// When the entry was written; orders entries inside one [date].
  final DateTime recordedAt;

  /// Local month, `YYYY-MM`.
  String get month => date.substring(0, 7);

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'date': date,
      'kind': kind.name,
      'title': title,
      if (detail != null) 'detail': detail,
      if (xp != null) 'xp': xp,
      'recorded_at': recordedAt.microsecondsSinceEpoch,
    };
  }
}
