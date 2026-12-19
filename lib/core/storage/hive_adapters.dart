import 'package:hive/hive.dart';

import '../../features/big_story/models/big_story_progress.dart';
import '../../features/big_story/models/quiz_result.dart';
import '../../features/discipline/models/discipline_progress.dart';
import '../../features/gamification/models/user_stats.dart';
import '../../features/ledger/models/ledger_entry.dart';
import '../../features/settings/models/user_settings.dart';
import 'hive_registry.dart';

// Models are stored as maps rather than positional fields so the schema can
// evolve without Hive migrations.

class UserStatsAdapter extends TypeAdapter<UserStats> {
  @override
  final int typeId = HiveTypeIds.userStats;

  @override
  UserStats read(BinaryReader reader) =>
      UserStats.fromMap(Map<String, dynamic>.from(reader.readMap()));

  @override
  void write(BinaryWriter writer, UserStats obj) =>
      writer.writeMap(obj.toMap());
}

class UserSettingsAdapter extends TypeAdapter<UserSettings> {
  @override
  final int typeId = HiveTypeIds.userSettings;

  @override
  UserSettings read(BinaryReader reader) =>
      UserSettings.fromMap(Map<String, dynamic>.from(reader.readMap()));

  @override
  void write(BinaryWriter writer, UserSettings obj) =>
      writer.writeMap(obj.toMap());
}

class BigStoryProgressAdapter extends TypeAdapter<BigStoryProgress> {
  @override
  final int typeId = HiveTypeIds.bigStoryProgress;

  @override
  BigStoryProgress read(BinaryReader reader) =>
      BigStoryProgress.fromMap(Map<String, dynamic>.from(reader.readMap()));

  @override
  void write(BinaryWriter writer, BigStoryProgress obj) =>
      writer.writeMap(obj.toMap());
}

class QuizResultRecordAdapter extends TypeAdapter<QuizResultRecord> {
  @override
  final int typeId = HiveTypeIds.quizResults;

  @override
  QuizResultRecord read(BinaryReader reader) =>
      QuizResultRecord.fromMap(Map<String, dynamic>.from(reader.readMap()));

  @override
  void write(BinaryWriter writer, QuizResultRecord obj) =>
      writer.writeMap(obj.toMap());
}

class DisciplineProgressAdapter extends TypeAdapter<DisciplineProgress> {
  @override
  final int typeId = HiveTypeIds.disciplineProgress;

  @override
  DisciplineProgress read(BinaryReader reader) =>
      DisciplineProgress.fromMap(Map<String, dynamic>.from(reader.readMap()));

  @override
  void write(BinaryWriter writer, DisciplineProgress obj) =>
      writer.writeMap(obj.toMap());
}

class LedgerEntryAdapter extends TypeAdapter<LedgerEntry> {
  @override
  final int typeId = HiveTypeIds.ledgerEntry;

  @override
  LedgerEntry read(BinaryReader reader) =>
      LedgerEntry.fromMap(Map<String, dynamic>.from(reader.readMap()));

  @override
  void write(BinaryWriter writer, LedgerEntry obj) =>
      writer.writeMap(obj.toMap());
}
