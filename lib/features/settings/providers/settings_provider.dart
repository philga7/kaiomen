import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/models/sabbath_day.dart';

enum ReadingPlan {
  bigStory,
  discipline,
}

class SettingsState {
  const SettingsState({
    this.sabbathDay = SabbathDay.sunday,
    this.notificationTime = const TimeOfDay(hour: 8, minute: 0),
    this.themeMode = ThemeMode.system,
    this.readingPlan = ReadingPlan.bigStory,
  });

  final SabbathDay sabbathDay;
  final TimeOfDay notificationTime;
  final ThemeMode themeMode;
  final ReadingPlan readingPlan;

  SettingsState copyWith({
    SabbathDay? sabbathDay,
    TimeOfDay? notificationTime,
    ThemeMode? themeMode,
    ReadingPlan? readingPlan,
  }) {
    return SettingsState(
      sabbathDay: sabbathDay ?? this.sabbathDay,
      notificationTime: notificationTime ?? this.notificationTime,
      themeMode: themeMode ?? this.themeMode,
      readingPlan: readingPlan ?? this.readingPlan,
    );
  }
}

class SettingsNotifier extends Notifier<SettingsState> {
  @override
  SettingsState build() => const SettingsState();

  void setSabbathDay(SabbathDay day) {
    state = state.copyWith(sabbathDay: day);
    // TODO: persist to Hive settings.sabbath_day
  }

  void setNotificationTime(TimeOfDay time) {
    state = state.copyWith(notificationTime: time);
    // TODO: persist to Hive settings.notification_time
  }

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
    // TODO: persist to Hive settings.theme_mode
  }

  void setReadingPlan(ReadingPlan plan) {
    state = state.copyWith(readingPlan: plan);
    // TODO: persist to Hive settings.reading_plan
  }
}

final settingsProvider =
    NotifierProvider<SettingsNotifier, SettingsState>(SettingsNotifier.new);
