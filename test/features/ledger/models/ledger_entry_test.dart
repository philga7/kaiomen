import 'package:flutter_test/flutter_test.dart';
import 'package:kindling/features/ledger/models/ledger_entry.dart';

void main() {
  test('an entry survives a map round trip', () {
    final entry = LedgerEntry(
      id: 'quizScored-1',
      date: '2026-12-19',
      kind: LedgerEntryKind.quizScored,
      title: 'The Arrival',
      detail: 'Quiz 2 of 2',
      xp: 75,
      recordedAt: DateTime(2026, 12, 19, 9, 30),
    );
    final back = LedgerEntry.fromMap(entry.toMap());
    expect(back.toMap(), entry.toMap());
    expect(back.kind, LedgerEntryKind.quizScored);
    expect(back.detail, 'Quiz 2 of 2');
    expect(back.xp, 75);
    expect(back.month, '2026-12');
  });

  test('a rest day keeps a null XP and no detail', () {
    final entry = LedgerEntry(
      id: 'rest-2026-12-13',
      date: '2026-12-13',
      kind: LedgerEntryKind.restDay,
      title: 'Sabbath rest',
      recordedAt: DateTime(2026, 12, 14, 8),
    );
    final map = entry.toMap();
    expect(map.containsKey('xp'), isFalse);
    expect(map.containsKey('detail'), isFalse);
    final back = LedgerEntry.fromMap(map);
    expect(back.xp, isNull);
    expect(back.detail, isNull);
  });

  test('the map is Firestore-safe: strings and ints only', () {
    final map = LedgerEntry(
      id: 'chapterRead-1',
      date: '2026-12-19',
      kind: LedgerEntryKind.chapterRead,
      title: 'Genesis 1',
      xp: 0,
      recordedAt: DateTime(2026, 12, 19),
    ).toMap();
    for (final value in map.values) {
      expect(value is String || value is int, isTrue, reason: '$value');
    }
    expect(map['kind'], 'chapterRead');
  });
}
