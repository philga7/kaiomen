import '../../../core/utils/saved_values.dart';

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

  /// A map with no readable date or kind has no true line to show, so the
  /// whole entry comes back as not [isReadable].
  factory LedgerEntry.fromMap(Map<String, dynamic> map) {
    final date = savedString(map['date']);
    final kind = LedgerEntryKind.values.asNameMap()[map['kind']];
    final recordedAt = savedInt(map['recorded_at']) ?? 0;
    return LedgerEntry(
      id: savedString(map['id']) ?? '',
      date: kind == null ? '' : date ?? '',
      kind: kind ?? LedgerEntryKind.chapterRead,
      title: savedString(map['title']) ?? '',
      detail: savedString(map['detail']),
      xp: savedInt(map['xp']),
      recordedAt: DateTime.fromMicrosecondsSinceEpoch(
        recordedAt >= -_maxEpochMicroseconds &&
                recordedAt <= _maxEpochMicroseconds
            ? recordedAt
            : 0,
      ),
    );
  }

  /// The furthest a [DateTime] reaches from 1970; beyond it, it throws.
  static const int _maxEpochMicroseconds = 8640000000000000 * 1000;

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

  /// False for a damaged record. The reading history leaves those out.
  bool get isReadable => _isoDay.hasMatch(date);

  static final _isoDay = RegExp(r'^\d{4}-\d{2}-\d{2}$');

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
